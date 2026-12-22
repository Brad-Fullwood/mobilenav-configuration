namespace BradFullwood.MobileNAV.Configuration;

using System.Utilities;

/// <summary>
/// Writes the scanner document as lines for report "BJF MN Scanner Login Codes": how to set up the scanner, how to add a
/// company, what to do when the camera does not open, the MobileNAV settings, a test, and one page per company with its code.
/// </summary>
codeunit 77838 "BJF MN Scanner Document"
{
    Access = Internal;

    /// <summary>Writes the lines of the document.</summary>
    /// <param name="TempSetup">The scanner values and login options.</param>
    /// <param name="TempLoginCode">The companies. Only the selected ones get a code.</param>
    /// <param name="TempDocLine">Receives the lines. Cleared first.</param>
    procedure Build(var TempSetup: Record "BJF MN Scanner Code Setup" temporary; var TempLoginCode: Record "BJF MN Login Code" temporary; var TempDocLine: Record "BJF MN Scanner Doc. Line" temporary)
    var
        TempSelected: Record "BJF MN Login Code" temporary;
    begin
        this.CheckSetup(TempSetup);
        TempSelected.Copy(TempLoginCode, true);
        TempSelected.Reset();
        TempSelected.SetRange(Selected, true);
        if TempSelected.IsEmpty() then
            Error(this.NoCompanyErr);

        TempDocLine.Reset();
        TempDocLine.DeleteAll(false);
        this.PageGroup := 1;
        this.SectionNo := 0;
        this.AddScannerSteps(TempSetup, TempDocLine);
        this.AddCompanySteps(TempSetup, TempDocLine);
        this.AddCheckSteps(TempSetup, TempDocLine);
        this.AddCodes(TempSetup, TempSelected, TempDocLine);
    end;

    local procedure CheckSetup(var TempSetup: Record "BJF MN Scanner Code Setup" temporary)
    begin
        if TempSetup."Scanner Name" = '' then
            Error(this.NoScannerErr);
        if not this.IsDeviceSpecific(TempSetup) then
            exit;
        if (TempSetup."Intent Action" = '') or (TempSetup."Data Id" = '') then
            Error(this.NoValuesErr);
    end;

    local procedure AddScannerSteps(var TempSetup: Record "BJF MN Scanner Code Setup" temporary; var TempDocLine: Record "BJF MN Scanner Doc. Line" temporary)
    var
        Catalog: Codeunit "BJF MN Scanner Catalog";
        Steps: JsonArray;
        Setting: JsonArray;
        StepToken: JsonToken;
    begin
        Steps := Catalog.GetSteps(TempSetup."Setup Id");
        if Steps.Count() = 0 then
            exit;
        this.AddHeading(TempDocLine, StrSubstNo(this.ScannerHeadingLbl, TempSetup."Scanner Name"));
        this.AddNote(TempDocLine, this.ScannerIntroLbl);
        foreach StepToken in Steps do
            if StepToken.IsArray() then begin
                Setting := StepToken.AsArray();
                this.AddSetting(TempDocLine, Setting.GetText(0), this.FillValue(Setting.GetText(1), TempSetup));
            end else
                this.AddStep(TempDocLine, StepToken.AsValue().AsText());
        if TempSetup."Guide URL" <> '' then
            this.AddNote(TempDocLine, StrSubstNo(this.GuideLbl, TempSetup."Guide Date", TempSetup."Guide URL"));
        // The MobileNAV steps start on a new page.
        this.PageGroup += 1;
    end;

    local procedure AddCompanySteps(var TempSetup: Record "BJF MN Scanner Code Setup" temporary; var TempDocLine: Record "BJF MN Scanner Doc. Line" temporary)
    begin
        this.AddHeading(TempDocLine, this.CompanyHeadingLbl);
        this.AddNote(TempDocLine, this.CompanyIntroLbl);
        this.AddStep(TempDocLine, this.OpenLoginLbl);
        this.AddStep(TempDocLine, this.ScanQrLbl);
        this.AddStep(TempDocLine, this.SaveLoginLbl);
        this.AddStep(TempDocLine, this.ImportLbl);

        this.AddHeading(TempDocLine, this.NoCameraHeadingLbl);
        if this.IsDeviceSpecific(TempSetup) then
            this.AddNote(TempDocLine, this.DeviceSpecificLbl);
        this.AddNote(TempDocLine, this.SwitchToCameraLbl);
        this.AddStep(TempDocLine, this.LogInAnyLbl);
        this.AddStep(TempDocLine, this.ChooseCameraLbl);
        this.AddStep(TempDocLine, this.ReopenLbl);
    end;

    local procedure AddCheckSteps(var TempSetup: Record "BJF MN Scanner Code Setup" temporary; var TempDocLine: Record "BJF MN Scanner Doc. Line" temporary)
    begin
        // Together with the steps before it, a device-specific scanner's values do not fit on one page.
        if this.IsDeviceSpecific(TempSetup) then
            this.PageGroup += 1;
        this.AddHeading(TempDocLine, this.CheckHeadingLbl);
        this.AddNote(TempDocLine, this.CheckIntroLbl);
        this.AddStep(TempDocLine, this.OpenScanningLbl);
        this.AddSetting(TempDocLine, this.BarcodeModeLbl, Format(TempSetup."Scanner Mode"));
        if this.IsDeviceSpecific(TempSetup) then begin
            this.AddStep(TempDocLine, this.ConfigureLbl);
            this.AddSetting(TempDocLine, this.IntentActionLbl, this.ValueOrEmpty(TempSetup."Intent Action"));
            this.AddSetting(TempDocLine, this.IntentCategoryLbl, this.ValueOrEmpty(TempSetup."Intent Category"));
            this.AddSetting(TempDocLine, this.DataIdLbl, this.ValueOrEmpty(TempSetup."Data Id"));
        end;

        this.AddHeading(TempDocLine, this.TestHeadingLbl);
        this.AddStep(TempDocLine, this.TestFieldLbl);
        this.AddStep(TempDocLine, this.TestScanLbl);
        if this.IsDeviceSpecific(TempSetup) then begin
            this.AddNote(TempDocLine, this.NothingLbl);
            this.AddNote(TempDocLine, this.TwiceLbl);
            this.AddOtherValues(TempSetup, TempDocLine);
        end;
    end;

    /// <summary>Adds the other value sets of the guide, for a scanner that has more than one.</summary>
    /// <param name="TempSetup">The scanner values and login options.</param>
    /// <param name="TempDocLine">Receives the lines.</param>
    local procedure AddOtherValues(var TempSetup: Record "BJF MN Scanner Code Setup" temporary; var TempDocLine: Record "BJF MN Scanner Doc. Line" temporary)
    var
        TempValues: Record "BJF MN Scanner Values" temporary;
        Catalog: Codeunit "BJF MN Scanner Catalog";
    begin
        Catalog.LoadValues(TempSetup."Setup Id", TempValues);
        if TempValues.Count() < 2 then
            exit;
        this.AddNote(TempDocLine, this.OtherValuesLbl);
        TempValues.FindSet();
        repeat
            if (TempValues."Intent Action" <> TempSetup."Intent Action") or (TempValues."Data Id" <> TempSetup."Data Id") then begin
                if TempValues."Intent Action" <> TempSetup."Intent Action" then
                    this.AddSetting(TempDocLine, this.IntentActionLbl, TempValues."Intent Action");
                this.AddSetting(TempDocLine, this.DataIdLbl, TempValues."Data Id");
            end;
        until TempValues.Next() = 0;
    end;

    local procedure AddCodes(var TempSetup: Record "BJF MN Scanner Code Setup" temporary; var TempSelected: Record "BJF MN Login Code" temporary; var TempDocLine: Record "BJF MN Scanner Doc. Line" temporary)
    var
        LoginCodeMgt: Codeunit "BJF MN Login Code Mgt.";
        TempBlob: Codeunit "Temp Blob";
        CodeInStream: InStream;
        CodeOutStream: OutStream;
    begin
        TempSelected.FindSet();
        repeat
            this.PageGroup += 1;
            this.AddHeading(TempDocLine, TempSelected."Login Name");
            this.AddSetting(TempDocLine, TempSelected.FieldCaption("Company Name"), TempSelected."Company Name");
            this.AddSetting(TempDocLine, TempSelected.FieldCaption(Environment), TempSelected.Environment);
            this.AddSetting(TempDocLine, TempSetup.FieldCaption("Scanner Name"), TempSetup."Scanner Name");

            TempBlob := LoginCodeMgt.DrawCode(LoginCodeMgt.BuildCodeText(TempSelected, TempSetup));
            this.InitLine(TempDocLine, TempDocLine.Kind::"QR Code");
            TempBlob.CreateInStream(CodeInStream);
            TempDocLine."QR Code".CreateOutStream(CodeOutStream);
            CopyStream(CodeOutStream, CodeInStream);
            TempDocLine.Insert(false);
            this.AddNote(TempDocLine, this.CodeNoteLbl);
        until TempSelected.Next() = 0;
    end;

    local procedure IsDeviceSpecific(var TempSetup: Record "BJF MN Scanner Code Setup" temporary): Boolean
    begin
        exit(TempSetup."Scanner Mode" = TempSetup."Scanner Mode"::"Device-specific");
    end;

    local procedure FillValue(Source: Text; var TempSetup: Record "BJF MN Scanner Code Setup" temporary): Text
    begin
        exit(this.ValueOrEmpty(
            Source.Replace(this.ActionTok, TempSetup."Intent Action")
                .Replace(this.CategoryTok, TempSetup."Intent Category")
                .Replace(this.DataIdTok, TempSetup."Data Id")));
    end;

    local procedure ValueOrEmpty(SettingValue: Text): Text
    begin
        if SettingValue = '' then
            exit(this.EmptyLbl);
        exit(SettingValue);
    end;

    local procedure AddHeading(var TempDocLine: Record "BJF MN Scanner Doc. Line" temporary; LineText: Text)
    begin
        this.StepNo := 0;
        this.SectionNo += 1;
        this.InitLine(TempDocLine, TempDocLine.Kind::Heading);
        TempDocLine.Validate(Content, CopyStr(LineText, 1, MaxStrLen(TempDocLine.Content)));
        TempDocLine.Insert(false);
    end;

    local procedure AddStep(var TempDocLine: Record "BJF MN Scanner Doc. Line" temporary; LineText: Text)
    begin
        this.StepNo += 1;
        this.InitLine(TempDocLine, TempDocLine.Kind::Step);
        TempDocLine.Validate("Step No.", this.StepNo);
        TempDocLine.Validate(Content, CopyStr(LineText, 1, MaxStrLen(TempDocLine.Content)));
        TempDocLine.Insert(false);
    end;

    local procedure AddSetting(var TempDocLine: Record "BJF MN Scanner Doc. Line" temporary; SettingName: Text; SettingValue: Text)
    begin
        this.InitLine(TempDocLine, TempDocLine.Kind::Setting);
        TempDocLine.Validate(Content, CopyStr(SettingName, 1, MaxStrLen(TempDocLine.Content)));
        TempDocLine.Validate("Setting Value", CopyStr(SettingValue, 1, MaxStrLen(TempDocLine."Setting Value")));
        TempDocLine.Insert(false);
    end;

    local procedure AddNote(var TempDocLine: Record "BJF MN Scanner Doc. Line" temporary; LineText: Text)
    begin
        this.InitLine(TempDocLine, TempDocLine.Kind::Note);
        TempDocLine.Validate(Content, CopyStr(LineText, 1, MaxStrLen(TempDocLine.Content)));
        TempDocLine.Insert(false);
    end;

    local procedure InitLine(var TempDocLine: Record "BJF MN Scanner Doc. Line" temporary; Kind: Enum "BJF MN Scanner Line Kind")
    var
        LineNo: Integer;
    begin
        LineNo := TempDocLine."Line No." + 1;
        TempDocLine.Init();
        Clear(TempDocLine."QR Code");
        TempDocLine.Validate("Line No.", LineNo);
        TempDocLine.Validate("Page Group", this.PageGroup);
        TempDocLine.Validate("Section No.", this.SectionNo);
        TempDocLine.Validate(Kind, Kind);
    end;

    var
        PageGroup: Integer;
        SectionNo: Integer;
        StepNo: Integer;
        NoCompanyErr: Label 'Select at least one company.';
        NoScannerErr: Label 'Choose a scanner.';
        NoValuesErr: Label 'Fill in Intent Action and Data Id under Barcode Settings.';
        ScannerHeadingLbl: Label 'Set up the %1', Comment = '%1 = scanner name';
        ScannerIntroLbl: Label 'Do these steps once on each scanner. The scanner and MobileNAV must have the same values, so type them exactly as shown.';
        GuideLbl: Label 'These settings come from MULTISOFT''s guide for this make (%1): %2', Comment = '%1 = year and month, %2 = web address';
        CompanyHeadingLbl: Label 'Add a company to MobileNAV';
        CompanyIntroLbl: Label 'Each code in this document adds one company and fills in the barcode settings. Every scanner uses the same codes, and the companies already on a scanner stay.';
        OpenLoginLbl: Label 'Open MobileNAV. If it is signed in, log out. On MobileNAV Login, tap the blue bar.';
        ScanQrLbl: Label 'Tap Actions, then Scan QR, and point the camera at the code of the company.';
        SaveLoginLbl: Label 'Tap Save and sign in. If MobileNAV says the login configuration already exists, change Name and tap Save again.';
        ImportLbl: Label 'If Import settings appears, tap OK. Then close MobileNAV and open it again.';
        NoCameraHeadingLbl: Label 'If Scan QR does not open the camera';
        DeviceSpecificLbl: Label 'If the screen shows DEVICE SPECIFIC, go back to MobileNAV Login, point the scanner at the code and press the scan button. If nothing happens, switch to the camera as below.';
        SwitchToCameraLbl: Label 'This is needed once. The companies already on the scanner stay in place.';
        LogInAnyLbl: Label 'Log in to any company in the list.';
        ChooseCameraLbl: Label 'Open the menu, then App settings, then Scanning. Under Barcode mode choose Camera and tap OK.';
        ReopenLbl: Label 'Log out, close MobileNAV and open it again. Then scan the code. The code sets the right barcode mode again.';
        CheckHeadingLbl: Label 'Check the MobileNAV settings';
        CheckIntroLbl: Label 'The code fills these in. Check them if a scan does not work, or type them if Import settings did not appear.';
        OpenScanningLbl: Label 'In MobileNAV, open the menu, then App settings, then Scanning.';
        ConfigureLbl: Label 'Tap Configure and check these values. Tap OK on both windows.';
        BarcodeModeLbl: Label 'Barcode mode';
        IntentActionLbl: Label 'Intent action';
        IntentCategoryLbl: Label 'Intent category';
        DataIdLbl: Label 'Data id';
        TestHeadingLbl: Label 'Test the scanner';
        TestFieldLbl: Label 'In MobileNAV, open a screen with a barcode field and tap the field.';
        TestScanLbl: Label 'Scan an item barcode. The value appears in the field once.';
        NothingLbl: Label 'If nothing appears, compare the values on the scanner with the values in MobileNAV.';
        TwiceLbl: Label 'If the value appears twice, turn off the keyboard output of the scanner.';
        OtherValuesLbl: Label 'If the values match and nothing appears, MULTISOFT''s guide says to try these values in MobileNAV for this make:';
        CodeNoteLbl: Label 'Print this page at full size. The code holds no user name or password.';
        EmptyLbl: Label '(leave empty)';
        ActionTok: Label '{action}', Locked = true;
        CategoryTok: Label '{category}', Locked = true;
        DataIdTok: Label '{dataId}', Locked = true;
}
