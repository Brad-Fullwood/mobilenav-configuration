namespace BradFullwood.MobileNAV.Configuration;

using System.Environment;
using System.Reflection;
using System.Text;
using System.Utilities;

/// <summary>
/// Makes the login codes of the scanner document. A code is a QR of a MobileNAV DeviceSettings file, the file the
/// Android app writes when a user exports the device settings: one login configuration plus the barcode settings.
/// Standard route checked: the login part comes from CreateLoginConfigElement on MobileNAV's Login Configuration page.
/// MobileNAV's own QR report was not used, because its code holds the login alone, and Show QR on the same page sends
/// the login to an outside web site to draw it.
/// </summary>
codeunit 77837 "BJF MN Login Code Mgt."
{
    Access = Internal;
    Permissions = tabledata Company = r,
                  tabledata "MobileNAV Master Data" = r;

    /// <summary>Fills a table with the companies of this environment. Those with MobileNAV set up come selected.</summary>
    /// <param name="TempLoginCode">Receives the companies. Cleared first.</param>
    procedure LoadCompanies(var TempLoginCode: Record "BJF MN Login Code" temporary)
    var
        Company: Record Company;
        LineNo: Integer;
    begin
        TempLoginCode.Reset();
        TempLoginCode.DeleteAll(false);
        Company.SetLoadFields(Name);
        if Company.FindSet() then
            repeat
                LineNo += 10000;
                TempLoginCode.Init();
                TempLoginCode.Validate("Line No.", LineNo);
                TempLoginCode.Validate("Company Name", Company.Name);
                TempLoginCode.Validate(Environment, this.CurrentEnvironment());
                TempLoginCode.Validate("Login Name", this.DefaultLoginName(TempLoginCode."Company Name", TempLoginCode.Environment));
                TempLoginCode.Validate("MobileNAV Set Up", this.IsSetUp(TempLoginCode."Company Name", TempLoginCode.Environment));
                TempLoginCode.Validate(Selected, TempLoginCode."MobileNAV Set Up");
                TempLoginCode.Insert(false);
            until Company.Next() = 0;
        if TempLoginCode.FindFirst() then; // Put the caller on the first row. An empty table has none.
    end;

    /// <summary>Returns whether MobileNAV is set up in a company. A company in another environment cannot be read.</summary>
    /// <param name="CompanyToUse">The company.</param>
    /// <param name="EnvironmentToUse">The environment of the company.</param>
    /// <returns>True when the company is in this environment and has MobileNAV's General Setup.</returns>
    procedure IsSetUp(CompanyToUse: Text[30]; EnvironmentToUse: Text[50]): Boolean
    var
        MasterData: Record "MobileNAV Master Data";
    begin
        if (CompanyToUse = '') or (EnvironmentToUse <> this.CurrentEnvironment()) then
            exit(false);
        exit(this.FindGeneralSetup(CompanyToUse, MasterData));
    end;

    /// <summary>Returns the login name to suggest: the company, and the environment as well when it is not production.</summary>
    /// <param name="CompanyToUse">The company.</param>
    /// <param name="EnvironmentToUse">The environment of the company.</param>
    /// <returns>The login name.</returns>
    procedure DefaultLoginName(CompanyToUse: Text[30]; EnvironmentToUse: Text[50]): Text[50]
    var
        TempLoginCode: Record "BJF MN Login Code" temporary;
        EnvironmentInformation: Codeunit "Environment Information";
    begin
        if (EnvironmentToUse = this.CurrentEnvironment()) and EnvironmentInformation.IsProduction() then
            exit(CompanyToUse);
        exit(CopyStr(StrSubstNo(this.LoginNameTok, CompanyToUse, EnvironmentToUse), 1, MaxStrLen(TempLoginCode."Login Name")));
    end;

    /// <summary>Returns the name of this environment, or of the server instance on-premises.</summary>
    /// <returns>The last part of the web service address, which is where MobileNAV takes it from.</returns>
    procedure CurrentEnvironment(): Text[50]
    var
        TempLoginCode: Record "BJF MN Login Code" temporary;
        UrlParts: List of [Text];
    begin
        UrlParts := this.ServiceUrlParts();
        exit(CopyStr(UrlParts.Get(UrlParts.Count()), 1, MaxStrLen(TempLoginCode.Environment)));
    end;

    /// <summary>Returns the text of a company's code.</summary>
    /// <param name="TempLoginCode">The company.</param>
    /// <param name="TempSetup">The scanner values and login options.</param>
    /// <returns>The DeviceSettings XML on one line. It starts with the XML declaration, because the app ignores a scan that does not.</returns>
    procedure BuildCodeText(var TempLoginCode: Record "BJF MN Login Code" temporary; var TempSetup: Record "BJF MN Scanner Code Setup" temporary): Text
    var
        MasterData: Record "MobileNAV Master Data";
        Xml: Codeunit "MobileNAV XML Wrapper";
        LoginConfiguration: Page "MobileNAV Login Configuration";
        CodeText: Text;
    begin
        TempLoginCode.TestField("Company Name");
        TempLoginCode.TestField(Environment);
        TempLoginCode.TestField("Login Name");
        this.GetLoginSetup(TempLoginCode, MasterData);

        Xml.Initialize(false, '', '');
        Xml.CreateDocumentElement(this.DeviceSettingsTok);
        Xml.SetAttribute(this.RootTok, this.TypeTok, this.AndroidTok);
        Xml.SetAttribute(this.RootTok, this.VersionTok, this.AppVersionTok);
        // No user, password or PIN: the user signs in on the device.
        LoginConfiguration.CreateLoginConfigElement(
            Xml, false, false, false, false, MasterData, TempLoginCode."Login Name", '', '', '', '', '',
            TempLoginCode."Company Name", TempSetup."Read-Only Login", TempSetup."Save Password");
        this.AddBarcodeSettings(Xml, TempSetup);
        CodeText := this.XmlDeclarationTok + this.ToAscii(this.RootOnOneLine(Xml));
        if StrLen(CodeText) > this.MaxCodeLength() then
            Error(this.CodeTooLongErr, TempLoginCode."Company Name", StrLen(CodeText), this.MaxCodeLength());
        exit(CodeText);
    end;

    /// <summary>Returns the number of ASCII characters the largest QR code holds at the low error correction level.</summary>
    /// <returns>The number of characters.</returns>
    local procedure MaxCodeLength(): Integer
    begin
        exit(2953);
    end;

    /// <summary>Draws a code.</summary>
    /// <param name="CodeText">The text of the code.</param>
    /// <returns>The picture.</returns>
    procedure DrawCode(CodeText: Text): Codeunit "Temp Blob"
    var
        TempEncodeSettings: Record "Barcode Encode Settings 2D" temporary;
        ImageProvider: Interface "Barcode Image Provider 2D";
    begin
        ImageProvider := Enum::"Barcode Image Provider 2D"::Dynamics2D;
        TempEncodeSettings.Init();
        // The low level keeps the squares of this long text large enough for a scanner to read from paper.
        TempEncodeSettings.Validate("Error Correction Level", TempEncodeSettings."Error Correction Level"::Low);
        TempEncodeSettings.Validate("Quite Zone Width", 4);
        TempEncodeSettings.Validate("Code Page", 65001);
        exit(ImageProvider.EncodeImage(CodeText, Enum::"Barcode Symbology 2D"::"QR-Code", TempEncodeSettings));
    end;

    /// <summary>
    /// Returns the MobileNAV setup the code takes its connection from. The company's own setup is used where it has one,
    /// otherwise this company's. Server and instance come from the web service address, as MobileNAV's Login Configuration
    /// page works them out. Its Initialize procedure was not called because it asks a question and changes the setup.
    /// </summary>
    /// <param name="TempLoginCode">The company.</param>
    /// <param name="MasterData">Returns the setup, with the connection filled in. It is not saved.</param>
    local procedure GetLoginSetup(var TempLoginCode: Record "BJF MN Login Code" temporary; var MasterData: Record "MobileNAV Master Data")
    var
        PlatformSpecific: Codeunit "MobileNAV Platform Specific";
        OwnSetup: Boolean;
    begin
        if TempLoginCode.Environment = this.CurrentEnvironment() then
            OwnSetup := this.FindGeneralSetup(TempLoginCode."Company Name", MasterData);
        // Every login in the cloud needs an app ID. On-premises a setup without one is complete.
        if OwnSetup and PlatformSpecific.IsSaaS() then
            OwnSetup := MasterData."O365 App ID" <> '';
        if not OwnSetup then
            if not this.FindGeneralSetup(CompanyName(), MasterData) then
                Error(this.NotSetUpErr, CompanyName());

        if PlatformSpecific.IsSaaS() then
            this.FillCloudConnection(MasterData, TempLoginCode.Environment)
        else
            this.FillServerConnection(MasterData, TempLoginCode.Environment);
    end;

    // The record goes to MobileNAV by value and is not saved, so no field needs its validation.
#pragma warning disable PC0037
    local procedure FillCloudConnection(var MasterData: Record "MobileNAV Master Data"; EnvironmentToUse: Text[50])
    var
        UrlParts: List of [Text];
    begin
        UrlParts := this.ServiceUrlParts();
        MasterData."Use SSL" := true;
        MasterData."Authentication Type" := MasterData."Authentication Type"::O365;
        MasterData.Server := CopyStr(StrSubstNo(this.PathTok, UrlParts.Get(3), UrlParts.Get(4)), 1, MaxStrLen(MasterData.Server));
        MasterData.Instance := CopyStr(StrSubstNo(this.PathTok, UrlParts.Get(5), EnvironmentToUse), 1, MaxStrLen(MasterData.Instance));
        if MasterData."O365 Tenant ID" = '' then
            MasterData."O365 Tenant ID" := CopyStr(UrlParts.Get(5), 1, MaxStrLen(MasterData."O365 Tenant ID"));
        if MasterData."O365 Redirect URI" = '' then
            MasterData."O365 Redirect URI" := this.RedirectUriTok;
        if MasterData."O365 App ID URI" = '' then
            MasterData."O365 App ID URI" := this.AppIdUriTok;
    end;

    local procedure FillServerConnection(var MasterData: Record "MobileNAV Master Data"; EnvironmentToUse: Text[50])
    var
        PlatformSpecific: Codeunit "MobileNAV Platform Specific";
        ServiceUrl: Text;
    begin
        // As MobileNAV does it: a custom address in General Setup goes before the address of the service, and it decides on
        // SSL even when the server is filled in.
        if MasterData."Server Name" = MasterData."Server Name"::Custom then
            ServiceUrl := MasterData."Web Service URL";
        if ServiceUrl = '' then
            ServiceUrl := PlatformSpecific.CalcSoapUrl();
        MasterData."Use SSL" := ServiceUrl.ToLower().StartsWith(this.HttpsTok);
        if MasterData.Server = '' then
            MasterData.Server := CopyStr(ServiceUrl.Substring(ServiceUrl.IndexOf('://') + 3).Split('/').Get(1), 1, MaxStrLen(MasterData.Server));
        MasterData.Instance := EnvironmentToUse;
    end;
#pragma warning restore PC0037

    local procedure FindGeneralSetup(CompanyToRead: Text; var MasterData: Record "MobileNAV Master Data"): Boolean
    begin
        Clear(MasterData);
        if CompanyToRead <> CompanyName() then
            if not MasterData.ChangeCompany(CompanyToRead) then
                exit(false);
        exit(MasterData.Get(MasterData.Type::General, '', 0, '', MasterData.Area::Normal));
    end;

    /// <summary>
    /// Returns the web service address in parts. In the cloud they are https:, an empty part, the server, the version, the
    /// tenant and the environment. On-premises the server is followed by the instance.
    /// </summary>
    /// <returns>The parts between the slashes.</returns>
    local procedure ServiceUrlParts(): List of [Text]
    var
        PlatformSpecific: Codeunit "MobileNAV Platform Specific";
    begin
        exit(PlatformSpecific.CalcSoapUrl().TrimEnd('/').Split('/'));
    end;

    local procedure AddBarcodeSettings(var Xml: Codeunit "MobileNAV XML Wrapper"; var TempSetup: Record "BJF MN Scanner Code Setup" temporary)
    begin
        Xml.CreateChildElement(this.RootTok, this.BarcodeSettingsTok, this.BarcodeSettingsTok, '');
        Xml.CreateChildElement(this.BarcodeSettingsTok, '', this.FocusBehaviorTok, Format(0));
        Xml.CreateChildElement(this.BarcodeSettingsTok, '', this.ScannerModeTok, Format(TempSetup."Scanner Mode".AsInteger()));
        Xml.CreateChildElement(this.BarcodeSettingsTok, '', this.NfcEnabledTok, this.FalseTok);
        Xml.CreateChildElement(this.BarcodeSettingsTok, '', this.RfidEnabledTok, this.FalseTok);
        // The app reads the list without checking that it is there, so it is written for every mode.
        Xml.CreateChildElement(this.BarcodeSettingsTok, this.SettingsTok, this.SettingsTok, '');
        if TempSetup."Scanner Mode" <> TempSetup."Scanner Mode"::"Device-specific" then
            exit;
        this.AddSetting(Xml, this.ActionKeyTok, TempSetup."Intent Action");
        this.AddSetting(Xml, this.CategoryKeyTok, TempSetup."Intent Category");
        this.AddSetting(Xml, this.DataIdKeyTok, TempSetup."Data Id");
    end;

    local procedure AddSetting(var Xml: Codeunit "MobileNAV XML Wrapper"; SettingKey: Text; SettingValue: Text)
    begin
        // Each pair takes over the id of the pair before it.
        Xml.CreateChildElement(this.SettingsTok, this.PairTok, this.PairTok, '');
        Xml.CreateChildElement(this.PairTok, '', this.KeyTok, SettingKey);
        Xml.CreateChildElement(this.PairTok, '', this.ValueTok, SettingValue);
    end;

    /// <summary>
    /// Returns the XML without its declaration, line breaks and indents. The platform indents the text whatever the
    /// whitespace options of ReadFrom and WriteTo say, so the lines are joined here. Every line starts and ends with a tag.
    /// </summary>
    /// <param name="Xml">The document.</param>
    /// <returns>The root element as text.</returns>
    local procedure RootOnOneLine(var Xml: Codeunit "MobileNAV XML Wrapper"): Text
    var
        TempBlob: Codeunit "Temp Blob";
        TypeHelper: Codeunit "Type Helper";
        XmlDoc: XmlDocument;
        RootElement: XmlElement;
        XmlInStream: InStream;
        XmlOutStream: OutStream;
        RootText: Text;
        TextLine: Text;
        Result: TextBuilder;
    begin
        TempBlob.CreateOutStream(XmlOutStream, TextEncoding::UTF8);
        Xml.SaveToStream(XmlOutStream);
        TempBlob.CreateInStream(XmlInStream, TextEncoding::UTF8);
        XmlDocument.ReadFrom(XmlInStream, XmlDoc);
        XmlDoc.GetRoot(RootElement);
        RootElement.WriteTo(RootText);
        foreach TextLine in RootText.Split(TypeHelper.LFSeparator()) do
            Result.Append(TextLine.Trim());
        exit(Result.ToText());
    end;

    /// <summary>
    /// Writes every character outside ASCII as an XML character reference, so an accented company name reads the same
    /// whatever encoding the scanner assumes.
    /// </summary>
    /// <param name="Source">The XML.</param>
    /// <returns>The same XML in ASCII.</returns>
    local procedure ToAscii(Source: Text): Text
    var
        Result: TextBuilder;
        Character: Char;
        CharacterNo: Integer;
        HighSurrogate: Integer;
    begin
        foreach Character in Source do begin
            CharacterNo := Character;
            case CharacterNo of
                0 .. 127:
                    Result.Append(Character);
                // An emoji is two characters in AL and one reference in XML.
                55296 .. 56319:
                    HighSurrogate := CharacterNo;
                56320 .. 57343:
                    Result.Append(this.CharacterReference(65536 + (HighSurrogate - 55296) * 1024 + CharacterNo - 56320));
                else
                    Result.Append(this.CharacterReference(CharacterNo));
            end;
        end;
        exit(Result.ToText());
    end;

    local procedure CharacterReference(CharacterNo: Integer): Text
    begin
        exit(StrSubstNo(this.CharacterReferenceTok, Format(CharacterNo, 0, 9)));
    end;

    var
        NotSetUpErr: Label 'MobileNAV is not set up in company %1. Open the page from a company that MobileNAV is set up in.', Comment = '%1 = company name';
        CodeTooLongErr: Label 'The code for %1 has %2 characters and a QR code holds %3. Shorten the login name or the barcode settings.', Comment = '%1 = company name, %2 = number of characters, %3 = largest number of characters';
        LoginNameTok: Label '%1 (%2)', Locked = true;
        PathTok: Label '%1/%2', Locked = true;
        HttpsTok: Label 'https:', Locked = true;
        RedirectUriTok: Label 'https://mobilenav.com', Locked = true;
        AppIdUriTok: Label 'https://api.businesscentral.dynamics.com', Locked = true;
        CharacterReferenceTok: Label '&#%1;', Locked = true;
        XmlDeclarationTok: Label '<?xml version="1.0" encoding="utf-8"?>', Locked = true;
        DeviceSettingsTok: Label 'DeviceSettings', Locked = true;
        RootTok: Label 'root', Locked = true;
        TypeTok: Label 'Type', Locked = true;
        AndroidTok: Label 'Android', Locked = true;
        VersionTok: Label 'Version', Locked = true;
        // The Android app the file format was read from and tested on. The app does not check it.
        AppVersionTok: Label '12.1.0.27', Locked = true;
        BarcodeSettingsTok: Label 'BarcodeSettings', Locked = true;
        FocusBehaviorTok: Label 'FocusBehavior', Locked = true;
        ScannerModeTok: Label 'ScannerMode', Locked = true;
        NfcEnabledTok: Label 'NfcEnabled', Locked = true;
        RfidEnabledTok: Label 'IsRfidEnabled', Locked = true;
        FalseTok: Label 'false', Locked = true;
        SettingsTok: Label 'Settings', Locked = true;
        PairTok: Label 'KeyValuePairs', Locked = true;
        KeyTok: Label 'Key', Locked = true;
        ValueTok: Label 'Value', Locked = true;
        ActionKeyTok: Label 'SettingBarcodeDeviceSpecAction', Locked = true;
        CategoryKeyTok: Label 'SettingBarcodeDeviceSpecCategory', Locked = true;
        DataIdKeyTok: Label 'SettingBarcodeDeviceSpecDataID', Locked = true;
}
