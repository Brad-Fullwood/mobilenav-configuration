namespace BradFullwood.MobileNAV.Example.Tests;

using BradFullwood.MobileNAV.Configuration;
using System.Environment;
using System.Reflection;
using System.Utilities;

/// <summary>
/// Checks the scanner login codes: every scanner in the shipped list makes a complete document, a code holds the login
/// and the barcode settings in the form the MobileNAV app reads, and each selected company gets a page of its own.
/// The tests keep everything in temporary records, or change MobileNAV's setup and roll it back with an error. MobileNAV
/// must be set up in the company, and the environment must be in the cloud and have a second company.
/// </summary>
codeunit 50163 "Scanner Login Codes Test"
{
    Subtype = Test;
    Access = Internal;
    Permissions = tabledata Company = r,
                  tabledata "MobileNAV Master Data" = rimd;

    /// <summary>Every scanner has a mode, and its document prints values where the shipped steps have placeholders.</summary>
    [Test]
    procedure EveryScannerMakesACompleteDocument()
    var
        TempDocLine: Record "BJF MN Scanner Doc. Line" temporary;
        TempLoginCode: Record "BJF MN Login Code" temporary;
        TempScanner: Record "BJF MN Scanner" temporary;
        TempSetup: Record "BJF MN Scanner Code Setup" temporary;
        Catalog: Codeunit "BJF MN Scanner Catalog";
        ScannerDocument: Codeunit "BJF MN Scanner Document";
        DoneSetups: List of [Text];
    begin
        // Given the shipped scanners and one company
        Catalog.LoadScanners(TempScanner);
        this.AssertTrue(TempScanner.Count() > 100, this.TooFewScannersErr);
        this.AddCompany(TempLoginCode, CopyStr(CompanyName(), 1, 30), true);

        TempScanner.FindSet();
        repeat
            // One scanner of each setup is enough, because the models of a setup share its steps and values.
            if not DoneSetups.Contains(TempScanner."Setup Id") then begin
                DoneSetups.Add(TempScanner."Setup Id");

                // When its document is written
                this.ChooseScanner(TempScanner, TempSetup);
                ScannerDocument.Build(TempSetup, TempLoginCode, TempDocLine);

                // Then it has a barcode mode, one code, and no placeholder left
                this.AssertTrue(TempScanner."Scanner Mode" <> TempScanner."Scanner Mode"::" ", TempScanner.Name);
                TempDocLine.SetRange(Kind, TempDocLine.Kind::"QR Code");
                this.AssertEqual(Format(1), Format(TempDocLine.Count()));
                TempDocLine.Reset();
                TempDocLine.SetFilter(Content, this.PlaceholderFilterTok);
                this.AssertTrue(TempDocLine.IsEmpty(), TempScanner.Name);
                TempDocLine.Reset();
                TempDocLine.SetFilter("Setting Value", this.PlaceholderFilterTok);
                this.AssertTrue(TempDocLine.IsEmpty(), TempScanner.Name);
            end;
        until TempScanner.Next() = 0;
    end;

    /// <summary>The code of a device-specific scanner holds the login, the mode and the three intent values.</summary>
    [Test]
    procedure CodeHoldsLoginAndBarcodeSettings()
    var
        TempLoginCode: Record "BJF MN Login Code" temporary;
        TempSetup: Record "BJF MN Scanner Code Setup" temporary;
        LoginCodeMgt: Codeunit "BJF MN Login Code Mgt.";
        TypeHelper: Codeunit "Type Helper";
        XmlDoc: XmlDocument;
        CodeText: Text;
    begin
        // Given a Datalogic scanner and this company
        this.ChooseSetup(this.DatalogicTok, TempSetup);
        this.AddCompany(TempLoginCode, CopyStr(CompanyName(), 1, 30), true);

        // When the code is made
        CodeText := LoginCodeMgt.BuildCodeText(TempLoginCode, TempSetup);

        // Then it is one line that starts with the XML declaration, which is what the app accepts
        this.AssertTrue(CodeText.StartsWith(this.XmlStartTok), CodeText);
        this.AssertTrue(CodeText.IndexOfAny(TypeHelper.CRLFSeparator()) = 0, CodeText);

        // And it holds the login and the barcode settings
        XmlDocument.ReadFrom(CodeText, XmlDoc);
        this.AssertEqual(CompanyName(), this.ReadNode(XmlDoc, this.CompanyPathTok));
        this.AssertEqual(TempLoginCode."Login Name", this.ReadNode(XmlDoc, this.LoginNamePathTok));
        this.AssertEqual(Format(1), this.ReadNode(XmlDoc, this.ModePathTok));
        this.AssertEqual(TempSetup."Intent Action", this.ReadNode(XmlDoc, StrSubstNo(this.SettingPathTok, this.ActionKeyTok)));
        this.AssertEqual(TempSetup."Intent Category", this.ReadNode(XmlDoc, StrSubstNo(this.SettingPathTok, this.CategoryKeyTok)));
        this.AssertEqual(TempSetup."Data Id", this.ReadNode(XmlDoc, StrSubstNo(this.SettingPathTok, this.DataIdKeyTok)));
    end;

    /// <summary>A camera code has the camera mode and an empty settings list, which the app needs to find.</summary>
    [Test]
    procedure CameraCodeHasAnEmptySettingsList()
    var
        TempLoginCode: Record "BJF MN Login Code" temporary;
        TempSetup: Record "BJF MN Scanner Code Setup" temporary;
        LoginCodeMgt: Codeunit "BJF MN Login Code Mgt.";
        XmlDoc: XmlDocument;
    begin
        // Given a phone camera and this company
        this.ChooseSetup(this.CameraTok, TempSetup);
        this.AddCompany(TempLoginCode, CopyStr(CompanyName(), 1, 30), true);

        // When the code is made
        XmlDocument.ReadFrom(LoginCodeMgt.BuildCodeText(TempLoginCode, TempSetup), XmlDoc);

        // Then the mode is camera and the list is there without values
        this.AssertEqual(Format(3), this.ReadNode(XmlDoc, this.ModePathTok));
        this.AssertEqual('', this.ReadNode(XmlDoc, this.SettingsPathTok));
    end;

    /// <summary>A company name with an ampersand and accented letters goes in as plain ASCII and reads back unchanged.</summary>
    [Test]
    procedure AccentedCompanyNameReadsBack()
    var
        TempLoginCode: Record "BJF MN Login Code" temporary;
        TempSetup: Record "BJF MN Scanner Code Setup" temporary;
        LoginCodeMgt: Codeunit "BJF MN Login Code Mgt.";
        XmlDoc: XmlDocument;
        CodeText: Text;
        Character: Char;
        CharacterNo: Integer;
    begin
        // Given a company in another environment with a name outside ASCII
        this.ChooseSetup(this.DatalogicTok, TempSetup);
        this.AddCompany(TempLoginCode, this.AccentedNameTok, true);
        TempLoginCode.Validate(Environment, this.OtherEnvironmentTok);
        TempLoginCode.Modify(false);

        // When the code is made
        CodeText := LoginCodeMgt.BuildCodeText(TempLoginCode, TempSetup);

        // Then every character is ASCII
        foreach Character in CodeText do begin
            CharacterNo := Character;
            this.AssertTrue(CharacterNo < 128, CodeText);
        end;

        // And the name reads back, with the other environment in the instance
        XmlDocument.ReadFrom(CodeText, XmlDoc);
        this.AssertEqual(this.AccentedNameTok, this.ReadNode(XmlDoc, this.CompanyPathTok));
        this.AssertTrue(this.ReadNode(XmlDoc, this.InstancePathTok).EndsWith(this.OtherEnvironmentTok), CodeText);
    end;

    /// <summary>Each selected company gets one code on a page of its own, and a company that is not selected gets none.</summary>
    [Test]
    procedure EachSelectedCompanyGetsItsOwnPage()
    var
        TempDocLine: Record "BJF MN Scanner Doc. Line" temporary;
        TempLoginCode: Record "BJF MN Login Code" temporary;
        TempSetup: Record "BJF MN Scanner Code Setup" temporary;
        ScannerDocument: Codeunit "BJF MN Scanner Document";
        LastPageGroup: Integer;
    begin
        // Given three companies of which two are selected
        this.ChooseSetup(this.DatalogicTok, TempSetup);
        this.AddCompany(TempLoginCode, 'BJF One', true);
        this.AddCompany(TempLoginCode, 'BJF Two', false);
        this.AddCompany(TempLoginCode, 'BJF Three', true);

        // When the document is written
        ScannerDocument.Build(TempSetup, TempLoginCode, TempDocLine);

        // Then there are two codes, each in a page group of its own after the scanner steps, the MobileNAV steps and the checks
        LastPageGroup := 3;
        TempDocLine.FindSet();
        repeat
            if TempDocLine.Kind = TempDocLine.Kind::"QR Code" then begin
                this.AssertEqual(Format(LastPageGroup + 1), Format(TempDocLine."Page Group"));
                LastPageGroup := TempDocLine."Page Group";
                TempDocLine.CalcFields("QR Code");
                this.AssertTrue(TempDocLine."QR Code".HasValue(), this.NoPictureErr);
            end;
        until TempDocLine.Next() = 0;
        this.AssertEqual(Format(5), Format(LastPageGroup));
    end;

    /// <summary>The report renders to a PDF file.</summary>
    [Test]
    procedure ReportRendersToPdf()
    var
        TempLoginCode: Record "BJF MN Login Code" temporary;
        TempSetup: Record "BJF MN Scanner Code Setup" temporary;
        ScannerLoginCodes: Report "BJF MN Scanner Login Codes";
        TempBlob: Codeunit "Temp Blob";
        PdfInStream: InStream;
        PdfOutStream: OutStream;
        FirstCharacters: Text;
    begin
        // Given a Datalogic scanner and this company
        this.ChooseSetup(this.DatalogicTok, TempSetup);
        this.AddCompany(TempLoginCode, CopyStr(CompanyName(), 1, 30), true);
        ScannerLoginCodes.SetDocument(TempSetup, TempLoginCode);

        // When the report is saved
        TempBlob.CreateOutStream(PdfOutStream);
        ScannerLoginCodes.SaveAs('', ReportFormat::Pdf, PdfOutStream);

        // Then the file is a PDF
        TempBlob.CreateInStream(PdfInStream);
        PdfInStream.ReadText(FirstCharacters, 4);
        this.AssertEqual(this.PdfStartTok, FirstCharacters);
    end;

    /// <summary>An emoji in the login name is one character reference, not two halves that no XML reader accepts.</summary>
    [Test]
    procedure EmojiInLoginNameReadsBack()
    var
        TempLoginCode: Record "BJF MN Login Code" temporary;
        TempSetup: Record "BJF MN Scanner Code Setup" temporary;
        LoginCodeMgt: Codeunit "BJF MN Login Code Mgt.";
        XmlDoc: XmlDocument;
    begin
        // Given a login name with an emoji
        this.ChooseSetup(this.CameraTok, TempSetup);
        this.AddCompany(TempLoginCode, CopyStr(CompanyName(), 1, 30), true);
        TempLoginCode.Validate("Login Name", this.EmojiNameTok);

        // When the code is made
        XmlDocument.ReadFrom(LoginCodeMgt.BuildCodeText(TempLoginCode, TempSetup), XmlDoc);

        // Then the name reads back
        this.AssertEqual(this.EmojiNameTok, this.ReadNode(XmlDoc, this.LoginNamePathTok));
    end;

    /// <summary>Barcode settings too long for a QR code give an error that names the company.</summary>
    [Test]
    procedure TooLongCodeNamesTheCompany()
    var
        TempLoginCode: Record "BJF MN Login Code" temporary;
        TempSetup: Record "BJF MN Scanner Code Setup" temporary;
        LoginCodeMgt: Codeunit "BJF MN Login Code Mgt.";
    begin
        // Given an intent action of full length in Japanese
        this.ChooseSetup(this.DatalogicTok, TempSetup);
        this.AddCompany(TempLoginCode, CopyStr(CompanyName(), 1, 30), true);
        TempSetup.Validate("Intent Action", CopyStr(PadStr('', 250, this.WideCharacterTok), 1, 250));

        // When the code is made
        asserterror LoginCodeMgt.BuildCodeText(TempLoginCode, TempSetup);

        // Then the error names the company and the limit
        this.AssertTrue(GetLastErrorText().Contains(CompanyName()) and GetLastErrorText().Contains(Format(2953)), GetLastErrorText());
    end;

    /// <summary>The longest company, environment and login names, in characters that take the most room, still fit in one code.</summary>
    [Test]
    procedure LongestNamesFitInOneCode()
    var
        TempLoginCode: Record "BJF MN Login Code" temporary;
        TempSetup: Record "BJF MN Scanner Code Setup" temporary;
        LoginCodeMgt: Codeunit "BJF MN Login Code Mgt.";
        CodeText: Text;
    begin
        // Given names of full length in Japanese, where each character is a reference of 8 characters
        this.ChooseSetup(this.DatalogicTok, TempSetup);
        this.AddCompany(TempLoginCode, CopyStr(PadStr('', 30, this.WideCharacterTok), 1, 30), true);
        TempLoginCode.Validate("Login Name", CopyStr(PadStr('', 50, this.WideCharacterTok), 1, 50));
        TempLoginCode.Validate(Environment, CopyStr(PadStr('', 50, 'E'), 1, 50));

        // When the code is made
        CodeText := LoginCodeMgt.BuildCodeText(TempLoginCode, TempSetup);

        // Then it draws, because a code over the limit stops with an error
        this.AssertTrue(LoginCodeMgt.DrawCode(CodeText).HasValue(), this.NoPictureErr);
    end;

    /// <summary>A company with its own MobileNAV setup is used even when the company the page is open in has none.</summary>
    [Test]
    procedure OwnSetupIsUsedWithoutTheCurrentCompany()
    begin
        asserterror this.CheckOwnSetup();
        this.AssertEqual(this.RollBackErr, GetLastErrorText());
    end;

    /// <summary>A company whose setup has no app ID gets the one of the current company.</summary>
    [Test]
    procedure SetupWithoutAppIdUsesTheCurrentCompany()
    begin
        asserterror this.CheckOwnSetupWithoutAppId();
        this.AssertEqual(this.RollBackErr, GetLastErrorText());
    end;

    /// <summary>Without any app ID there is an error that names the field, not a code that cannot sign in.</summary>
    [Test]
    procedure MissingAppIdStopsTheCode()
    var
        MasterData: Record "MobileNAV Master Data";
    begin
        asserterror this.BuildWithoutAppId();
        this.AssertTrue(GetLastErrorText().Contains(MasterData.FieldCaption("O365 App ID")), GetLastErrorText());
    end;

    /// <summary>MobileNAV Set Up is true for a company of this environment with a setup, and false for any other row.</summary>
    [Test]
    procedure SetUpIsOnlyTrueInThisEnvironment()
    var
        LoginCodeMgt: Codeunit "BJF MN Login Code Mgt.";
        CurrentCompany: Text[30];
    begin
        CurrentCompany := CopyStr(CompanyName(), 1, MaxStrLen(CurrentCompany));
        this.AssertTrue(LoginCodeMgt.IsSetUp(CurrentCompany, LoginCodeMgt.CurrentEnvironment()), CurrentCompany);
        this.AssertTrue(not LoginCodeMgt.IsSetUp(CurrentCompany, this.OtherEnvironmentTok), this.OtherEnvironmentTok);
        this.AssertTrue(not LoginCodeMgt.IsSetUp(this.AccentedNameTok, LoginCodeMgt.CurrentEnvironment()), this.AccentedNameTok);
    end;

    /// <summary>Gives another company its own setup, deletes the current one, checks the code and rolls back.</summary>
    local procedure CheckOwnSetup()
    var
        MasterData: Record "MobileNAV Master Data";
        OtherCompany: Text[30];
    begin
        OtherCompany := this.SetUpOtherCompany(this.OtherAppIdTok);
        this.GetGeneralSetup(MasterData);
        MasterData.Delete(false);
        this.AssertEqual(this.OtherAppIdTok, this.ReadAppId(OtherCompany));
        Error(this.RollBackErr);
    end;

    /// <summary>Gives another company a setup without an app ID, checks the code and rolls back.</summary>
    local procedure CheckOwnSetupWithoutAppId()
    var
        MasterData: Record "MobileNAV Master Data";
        OtherCompany: Text[30];
    begin
        OtherCompany := this.SetUpOtherCompany('');
        this.GetGeneralSetup(MasterData);
        this.AssertEqual(MasterData."O365 App ID", this.ReadAppId(OtherCompany));
        Error(this.RollBackErr);
    end;

    /// <summary>Clears the app ID of the current company and makes a code. The error rolls the change back.</summary>
    local procedure BuildWithoutAppId()
    var
        MasterData: Record "MobileNAV Master Data";
    begin
        this.GetGeneralSetup(MasterData);
        // The change is rolled back, so the field needs no validation.
#pragma warning disable PC0037
        MasterData."O365 App ID" := '';
#pragma warning restore PC0037
        MasterData.Modify(false);
        this.ReadAppId(CopyStr(CompanyName(), 1, 30));
        Error(this.RollBackErr);
    end;

    /// <summary>Copies the setup of this company to another one, with another app ID.</summary>
    /// <param name="AppId">The app ID to give it.</param>
    /// <returns>The name of the other company.</returns>
    local procedure SetUpOtherCompany(AppId: Text[50]): Text[30]
    var
        Company: Record Company;
        MasterData: Record "MobileNAV Master Data";
        OtherMasterData: Record "MobileNAV Master Data";
    begin
        Company.SetLoadFields(Name);
        Company.SetFilter(Name, '<>%1', CompanyName());
        this.AssertTrue(Company.FindFirst(), this.NoSecondCompanyErr);
        this.GetGeneralSetup(MasterData);
        OtherMasterData.ChangeCompany(Company.Name);
        OtherMasterData.TransferFields(MasterData, true);
        // The change is rolled back, so the field needs no validation.
#pragma warning disable PC0037
        OtherMasterData."O365 App ID" := AppId;
#pragma warning restore PC0037
        if not OtherMasterData.Insert(false) then
            OtherMasterData.Modify(false);
        exit(Company.Name);
    end;

    local procedure GetGeneralSetup(var MasterData: Record "MobileNAV Master Data")
    begin
        this.AssertTrue(MasterData.Get(MasterData.Type::General, '', 0, '', MasterData.Area::Normal), MasterData.TableCaption());
    end;

    /// <summary>Makes the code of a company of this environment and returns the app ID in it.</summary>
    /// <param name="CompanyToUse">The company.</param>
    /// <returns>The app ID.</returns>
    local procedure ReadAppId(CompanyToUse: Text[30]): Text
    var
        TempLoginCode: Record "BJF MN Login Code" temporary;
        TempSetup: Record "BJF MN Scanner Code Setup" temporary;
        LoginCodeMgt: Codeunit "BJF MN Login Code Mgt.";
        XmlDoc: XmlDocument;
    begin
        this.ChooseSetup(this.CameraTok, TempSetup);
        this.AddCompany(TempLoginCode, CompanyToUse, true);
        XmlDocument.ReadFrom(LoginCodeMgt.BuildCodeText(TempLoginCode, TempSetup), XmlDoc);
        exit(this.ReadNode(XmlDoc, this.AppIdPathTok));
    end;

    /// <summary>Fills in the setup of the first scanner that has the setup id.</summary>
    /// <param name="SetupId">The setup id of the shipped list.</param>
    /// <param name="TempSetup">Receives the setup.</param>
    local procedure ChooseSetup(SetupId: Text; var TempSetup: Record "BJF MN Scanner Code Setup" temporary)
    var
        TempScanner: Record "BJF MN Scanner" temporary;
        Catalog: Codeunit "BJF MN Scanner Catalog";
    begin
        Catalog.LoadScanners(TempScanner);
        TempScanner.SetRange("Setup Id", SetupId);
        this.AssertTrue(TempScanner.FindFirst(), SetupId);
        this.ChooseScanner(TempScanner, TempSetup);
    end;

    /// <summary>Fills in the setup of a scanner. A scanner whose guide gives no values gets typed ones, as the user would do.</summary>
    /// <param name="TempScanner">The scanner.</param>
    /// <param name="TempSetup">Receives the setup.</param>
    local procedure ChooseScanner(var TempScanner: Record "BJF MN Scanner" temporary; var TempSetup: Record "BJF MN Scanner Code Setup" temporary)
    var
        TempValues: Record "BJF MN Scanner Values" temporary;
        Catalog: Codeunit "BJF MN Scanner Catalog";
    begin
        Catalog.LoadValues(TempScanner."Setup Id", TempValues);
        TempSetup.Init();
        TempSetup.Validate("Scanner Name", TempScanner.Name);
        TempSetup.Validate("Setup Id", TempScanner."Setup Id");
        TempSetup.Validate("Scanner Mode", TempScanner."Scanner Mode");
        TempSetup.Validate("Intent Action", TempValues."Intent Action");
        TempSetup.Validate("Intent Category", TempValues."Intent Category");
        TempSetup.Validate("Data Id", TempValues."Data Id");
        if Catalog.GetReadFromDeviceText(TempScanner."Setup Id") = '' then
            exit;
        TempSetup.Validate("Intent Action", this.TypedValueTok);
        TempSetup.Validate("Data Id", this.TypedValueTok);
    end;

    /// <summary>Adds a company of this environment to the list.</summary>
    /// <param name="TempLoginCode">The list.</param>
    /// <param name="NameToAdd">The company name.</param>
    /// <param name="IsSelected">Whether the company gets a code.</param>
    local procedure AddCompany(var TempLoginCode: Record "BJF MN Login Code" temporary; NameToAdd: Text[30]; IsSelected: Boolean)
    var
        LoginCodeMgt: Codeunit "BJF MN Login Code Mgt.";
        LineNo: Integer;
    begin
        LineNo := TempLoginCode."Line No." + 10000;
        TempLoginCode.Init();
        TempLoginCode.Validate("Line No.", LineNo);
        TempLoginCode.Validate("Company Name", NameToAdd);
        TempLoginCode.Validate(Environment, LoginCodeMgt.CurrentEnvironment());
        TempLoginCode.Validate("Login Name", NameToAdd);
        TempLoginCode.Validate(Selected, IsSelected);
        TempLoginCode.Insert(false);
    end;

    /// <summary>Returns the text of a node, or fails when the node is missing.</summary>
    /// <param name="XmlDoc">The document.</param>
    /// <param name="NodePath">The path of the node.</param>
    /// <returns>The text.</returns>
    local procedure ReadNode(XmlDoc: XmlDocument; NodePath: Text): Text
    var
        FoundNode: XmlNode;
    begin
        if not XmlDoc.SelectSingleNode(NodePath, FoundNode) then
            Error(this.NoNodeErr, NodePath);
        exit(FoundNode.AsXmlElement().InnerText());
    end;

    local procedure AssertEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error(this.MismatchErr, Expected, Actual);
    end;

    local procedure AssertTrue(Condition: Boolean; Message: Text)
    begin
        if not Condition then
            Error(ErrorInfo.Create(Message));
    end;

    var
        DatalogicTok: Label 'DATALOGIC', Locked = true;
        CameraTok: Label 'CAMERA', Locked = true;
        TypedValueTok: Label 'typed.value', Locked = true;
        OtherEnvironmentTok: Label 'BJFOther', Locked = true;
        AccentedNameTok: Label 'Café & Søn GmbH', Locked = true;
        EmojiNameTok: Label 'Van 🚚 1', Locked = true;
        WideCharacterTok: Label '倉', Locked = true;
        OtherAppIdTok: Label '11111111-2222-3333-4444-555555555555', Locked = true;
        PlaceholderFilterTok: Label '*{*', Locked = true;
        XmlStartTok: Label '<?xml', Locked = true;
        PdfStartTok: Label '%PDF', Locked = true;
        CompanyPathTok: Label '/DeviceSettings/LoginConfiguration/Company', Locked = true;
        LoginNamePathTok: Label '/DeviceSettings/LoginConfiguration/ConfigurationName', Locked = true;
        AppIdPathTok: Label '/DeviceSettings/LoginConfiguration/O365AppID', Locked = true;
        InstancePathTok: Label '/DeviceSettings/LoginConfiguration/Instance', Locked = true;
        ModePathTok: Label '/DeviceSettings/BarcodeSettings/ScannerMode', Locked = true;
        SettingsPathTok: Label '/DeviceSettings/BarcodeSettings/Settings', Locked = true;
        SettingPathTok: Label '/DeviceSettings/BarcodeSettings/Settings/KeyValuePairs[Key="%1"]/Value', Locked = true;
        ActionKeyTok: Label 'SettingBarcodeDeviceSpecAction', Locked = true;
        CategoryKeyTok: Label 'SettingBarcodeDeviceSpecCategory', Locked = true;
        DataIdKeyTok: Label 'SettingBarcodeDeviceSpecDataID', Locked = true;
        MismatchErr: Label 'Expected %1, got %2.', Comment = '%1 = expected value, %2 = actual value';
        NoNodeErr: Label 'The code has no node %1.', Comment = '%1 = path of the node';
        NoSecondCompanyErr: Label 'The environment has no second company.';
        RollBackErr: Label 'The checks passed. This error rolls the changes back.';
        NoPictureErr: Label 'The code has no picture.';
        TooFewScannersErr: Label 'The shipped list has 100 scanners or fewer.';
}
