namespace BradFullwood.MobileNAV.Configuration;

using Microsoft.Foundation.Company;

/// <summary>
/// Prints the setup steps for a scanner and one login code per company. Page "BJF MN Scanner Login Codes" fills it with
/// SetDocument. The dataset is one list of lines, so one layout serves every make of scanner.
/// </summary>
report 77836 "BJF MN Scanner Login Codes"
{
    ApplicationArea = All;
    Caption = 'MobileNAV Scanner Login Codes';
    DefaultRenderingLayout = ScannerLoginCodesRdlc;
    Extensible = false;
    Permissions = tabledata "Company Information" = r;
    UsageCategory = None;

    dataset
    {
        dataitem(DocLine; "BJF MN Scanner Doc. Line")
        {
            DataItemTableView = sorting("Line No.");
            UseTemporary = true;

            column(ReportTitle; this.TitleLbl)
            {
            }
            column(ScannerName; this.ScannerName)
            {
            }
            column(CompanyDisplayName; this.CompanyDisplayName)
            {
            }
            column(CompanyLogo; this.CompanyInformation.Picture)
            {
            }
            column(PageCaption; this.PageLbl)
            {
            }
            column(LineNo; "Line No.")
            {
            }
            column(PageGroup; "Page Group")
            {
            }
            column(SectionNo; "Section No.")
            {
            }
            column(Kind; Kind.AsInteger())
            {
            }
            column(StepNo; "Step No.")
            {
            }
            column(LineText; Content)
            {
            }
            column(LineValue; "Setting Value")
            {
            }
            column(QRCode; "QR Code")
            {
            }

            trigger OnPreDataItem()
            begin
                if DocLine.IsEmpty() then
                    Error(this.NoLinesErr);
            end;

            trigger OnAfterGetRecord()
            begin
                DocLine.CalcFields("QR Code");
                // The layout reads the logo from the first line only.
                if DocLine."Line No." > 1 then
                    Clear(this.CompanyInformation.Picture);
            end;
        }
    }

    rendering
    {
        layout(ScannerLoginCodesRdlc)
        {
            Caption = 'MobileNAV Scanner Login Codes';
            LayoutFile = './src/Scanner/MNScannerLoginCodes.rdlc';
            Summary = 'Scanner setup steps, then one page per company with its QR code.';
            Type = RDLC;
        }
    }

    trigger OnPreReport()
    begin
        this.CompanyInformation.SetAutoCalcFields(Picture);
        if this.CompanyInformation.Get() then
            this.CompanyDisplayName := this.CompanyInformation.Name;
    end;

    /// <summary>Sets what the report prints.</summary>
    /// <param name="TempSetup">The scanner values and login options.</param>
    /// <param name="TempLoginCode">The companies. Only the selected ones get a code.</param>
    internal procedure SetDocument(var TempSetup: Record "BJF MN Scanner Code Setup" temporary; var TempLoginCode: Record "BJF MN Login Code" temporary)
    var
        ScannerDocument: Codeunit "BJF MN Scanner Document";
    begin
        this.ScannerName := TempSetup."Scanner Name";
        ScannerDocument.Build(TempSetup, TempLoginCode, DocLine);
    end;

    var
        CompanyInformation: Record "Company Information";
        CompanyDisplayName: Text;
        ScannerName: Text;
        TitleLbl: Label 'MobileNAV scanner setup and login codes';
        PageLbl: Label 'Page';
        NoLinesErr: Label 'Open MobileNAV Scanner Login Codes, choose the scanner and the companies, and print from there.';
}
