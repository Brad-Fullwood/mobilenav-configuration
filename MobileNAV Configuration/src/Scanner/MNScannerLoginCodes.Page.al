namespace BradFullwood.MobileNAV.Configuration;

using System.Utilities;

/// <summary>
/// Makes the document a warehouse needs to put MobileNAV on its scanners: choose the scanner and the companies, and download
/// or print the setup steps for that scanner with one QR code per company. Each code holds the login and the barcode settings.
/// </summary>
page 77836 "BJF MN Scanner Login Codes"
{
    AdditionalSearchTerms = 'MobileNAV,scanner,QR code,barcode settings,login,wedge,intent,Datalogic,Zebra,Honeywell';
    ApplicationArea = All;
    Caption = 'MobileNAV Scanner Login Codes';
    DataCaptionExpression = Rec."Scanner Name";
    DeleteAllowed = false;
    Extensible = false;
    InsertAllowed = false;
    // A card and a list plus open read-only. A worksheet opens ready to edit.
    PageType = Worksheet;
    Permissions = tabledata "MobileNAV Master Data" = r;
    SourceTable = "BJF MN Scanner Code Setup";
    SourceTableTemporary = true;
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            group(ScannerGroup)
            {
                Caption = 'Scanner';

                field(ScannerNameField; Rec."Scanner Name")
                {
                    ShowMandatory = true;

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        exit(this.LookupScanner(Text));
                    end;

                    trigger OnValidate()
                    begin
                        this.SelectScanner();
                    end;
                }
                field(ScannerModeField; Rec."Scanner Mode")
                {
                    Editable = false;
                }
                field(GuideUrlField; Rec."Guide URL")
                {
                    Editable = false;
                }
                group(ReadFromDeviceGroup)
                {
                    // The group is hidden and not the field, because the client did not show the field again.
                    ShowCaption = false;
                    Visible = this.ReadFromDevice;

                    field(ReadFromDeviceField; this.ReadFromDeviceText)
                    {
                        Caption = 'Values to Read on the Scanner';
                        Editable = false;
                        MultiLine = true;
                        ToolTip = 'Specifies where the scanner shows its values, for a make whose guide does not give them.';
                    }
                }
            }
            group(ValuesGroup)
            {
                Caption = 'Barcode Settings';
                Visible = this.DeviceSpecific;

                field(IntentActionField; Rec."Intent Action")
                {
                    ShowMandatory = true;
                }
                field(IntentCategoryField; Rec."Intent Category")
                {
                }
                field(DataIdField; Rec."Data Id")
                {
                    ShowMandatory = true;
                }
            }
            group(LoginGroup)
            {
                Caption = 'Login';

                field(SavePasswordField; Rec."Save Password")
                {
                }
                field(ReadOnlyLoginField; Rec."Read-Only Login")
                {
                }
            }
            part(CompaniesPart; "BJF MN Login Codes Part")
            {
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DownloadDocument)
            {
                Caption = 'Download Document (.pdf)';
                Image = SendAsPDF;
                ToolTip = 'Downloads the setup steps for the scanner and one QR code per selected company as a PDF file.';

                trigger OnAction()
                begin
                    this.DownloadPdf();
                end;
            }
            action(PrintDocument)
            {
                Caption = 'Print Document';
                Ellipsis = true;
                Image = Print;
                ToolTip = 'Prints or previews the setup steps for the scanner and one QR code per selected company.';

                trigger OnAction()
                var
                    ScannerLoginCodes: Report "BJF MN Scanner Login Codes";
                begin
                    this.FillReport(ScannerLoginCodes);
                    ScannerLoginCodes.RunModal();
                end;
            }
            action(ChooseValues)
            {
                Caption = 'Other Values';
                Enabled = this.HasOtherValues;
                Image = SelectEntries;
                ToolTip = 'Shows the other barcode settings MULTISOFT''s guide says to try for this scanner. Use them when a test scan shows nothing.';

                trigger OnAction()
                begin
                    this.LookupValues();
                end;
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Process';

                actionref(DownloadDocument_Promoted; DownloadDocument)
                {
                }
                actionref(PrintDocument_Promoted; PrintDocument)
                {
                }
                actionref(ChooseValues_Promoted; ChooseValues)
                {
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Validate("Entry No.", 1);
        this.SetLoginDefaults();
        Rec.Insert(false);
        this.Catalog.LoadScanners(this.TempScanner);
        CurrPage.CompaniesPart.Page.LoadCompanies();
    end;

    local procedure SetLoginDefaults()
    var
        MasterData: Record "MobileNAV Master Data";
    begin
        MasterData.SetLoadFields("Save Password Enabled", "ReadOnly Login Config.");
        if not MasterData.Get(MasterData.Type::General, '', 0, '', MasterData.Area::Normal) then
            exit;
        Rec.Validate("Save Password", MasterData."Save Password Enabled");
        Rec.Validate("Read-Only Login", MasterData."ReadOnly Login Config.");
    end;

    local procedure LookupScanner(var ScannerName: Text): Boolean
    var
        ScannerList: Page "BJF MN Scanner List";
    begin
        this.TempScanner.Reset();
        if this.TempScanner.Get(Rec."Scanner Name") then; // The list opens on the current scanner when there is one.
        ScannerList.SetScanners(this.TempScanner);
        ScannerList.LookupMode(true);
        if ScannerList.RunModal() <> Action::LookupOK then
            exit(false);
        ScannerList.GetRecord(this.TempScanner);
        ScannerName := this.TempScanner.Name;
        exit(true);
    end;

    /// <summary>Fills in the settings of the scanner the user chose. A part of the name is enough when one scanner has it.</summary>
    local procedure SelectScanner()
    var
        TempValues: Record "BJF MN Scanner Values" temporary;
    begin
        if Rec."Scanner Name" = '' then
            this.ClearScanner()
        else
            this.FindScanner();
        this.Catalog.LoadValues(this.TempScanner."Setup Id", TempValues);
        Rec.Validate("Scanner Name", this.TempScanner.Name);
        Rec.Validate("Setup Id", this.TempScanner."Setup Id");
        Rec.Validate("Scanner Mode", this.TempScanner."Scanner Mode");
        Rec.Validate("Guide URL", this.TempScanner."Guide URL");
        Rec.Validate("Guide Date", this.TempScanner."Guide Date");
        this.UseValues(TempValues);
        this.HasOtherValues := TempValues.Count() > 1;
        this.ReadFromDeviceText := this.Catalog.GetReadFromDeviceText(Rec."Setup Id");
        this.ReadFromDevice := this.ReadFromDeviceText <> '';
        this.DeviceSpecific := Rec."Scanner Mode" = Rec."Scanner Mode"::"Device-specific";
        CurrPage.Update(true);
    end;

    local procedure ClearScanner()
    begin
        this.TempScanner.Init();
        this.TempScanner.Validate(Name, '');
    end;

    local procedure FindScanner()
    var
        FoundName: Text[100];
        TypedText: Text;
        MatchCount: Integer;
    begin
        this.TempScanner.Reset();
        if this.TempScanner.Get(Rec."Scanner Name") then
            exit;
        // A filter was not used, because the text the user types can hold filter characters.
        TypedText := Rec."Scanner Name".Trim().ToLower();
        if this.TempScanner.FindSet() then
            repeat
                if this.TempScanner.Name.ToLower().Contains(TypedText) then begin
                    FoundName := this.TempScanner.Name;
                    MatchCount += 1;
                end;
            until this.TempScanner.Next() = 0;
        if (MatchCount <> 1) or not this.TempScanner.Get(FoundName) then
            Error(this.ScannerNotFoundErr, Rec."Scanner Name");
    end;

    local procedure LookupValues()
    var
        TempValues: Record "BJF MN Scanner Values" temporary;
        ValuesList: Page "BJF MN Scanner Values List";
    begin
        this.Catalog.LoadValues(Rec."Setup Id", TempValues);
        ValuesList.SetValues(TempValues);
        ValuesList.LookupMode(true);
        if ValuesList.RunModal() <> Action::LookupOK then
            exit;
        ValuesList.GetRecord(TempValues);
        this.UseValues(TempValues);
        CurrPage.Update(true);
    end;

    local procedure UseValues(var TempValues: Record "BJF MN Scanner Values" temporary)
    begin
        Rec.Validate("Intent Action", TempValues."Intent Action");
        Rec.Validate("Intent Category", TempValues."Intent Category");
        Rec.Validate("Data Id", TempValues."Data Id");
    end;

    local procedure FillReport(var ScannerLoginCodes: Report "BJF MN Scanner Login Codes")
    var
        TempLoginCode: Record "BJF MN Login Code" temporary;
    begin
        CurrPage.CompaniesPart.Page.GetCompanies(TempLoginCode);
        ScannerLoginCodes.SetDocument(Rec, TempLoginCode);
    end;

    local procedure DownloadPdf()
    var
        ScannerLoginCodes: Report "BJF MN Scanner Login Codes";
        TempBlob: Codeunit "Temp Blob";
        PdfInStream: InStream;
        PdfOutStream: OutStream;
        FileName: Text;
    begin
        this.FillReport(ScannerLoginCodes);
        TempBlob.CreateOutStream(PdfOutStream);
        ScannerLoginCodes.SaveAs('', ReportFormat::Pdf, PdfOutStream);
        TempBlob.CreateInStream(PdfInStream);
        FileName := StrSubstNo(this.FileNameLbl, Rec."Scanner Name".Replace('/', '-'));
        DownloadFromStream(PdfInStream, '', '', '', FileName);
    end;

    var
        TempScanner: Record "BJF MN Scanner" temporary;
        Catalog: Codeunit "BJF MN Scanner Catalog";
        DeviceSpecific: Boolean;
        HasOtherValues: Boolean;
        ReadFromDevice: Boolean;
        ReadFromDeviceText: Text;
        ScannerNotFoundErr: Label 'No single scanner in the list matches %1. Choose one from the list, or choose Other scanner and type its values.', Comment = '%1 = the text the user typed';
        FileNameLbl: Label 'MobileNAV login codes - %1.pdf', Comment = '%1 = scanner name';
}
