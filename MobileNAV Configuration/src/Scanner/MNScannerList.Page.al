namespace BradFullwood.MobileNAV.Configuration;

/// <summary>The scanners the user can choose on the MobileNAV Scanner Login Codes card.</summary>
page 77837 "BJF MN Scanner List"
{
    ApplicationArea = All;
    Caption = 'MobileNAV Scanners';
    Editable = false;
    Extensible = false;
    PageType = List;
    SourceTable = "BJF MN Scanner";
    SourceTableTemporary = true;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Scanners)
            {
                field(NameField; Rec.Name)
                {
                }
                field(ManufacturerField; Rec.Manufacturer)
                {
                }
                field(ScannerModeField; Rec."Scanner Mode")
                {
                }
                field(GuideDateField; Rec."Guide Date")
                {
                }
                field(GuideUrlField; Rec."Guide URL")
                {
                }
            }
        }
    }

    /// <summary>Sets the scanners the list shows.</summary>
    /// <param name="TempScanner">The scanners.</param>
    internal procedure SetScanners(var TempScanner: Record "BJF MN Scanner" temporary)
    begin
        Rec.Copy(TempScanner, true);
    end;
}
