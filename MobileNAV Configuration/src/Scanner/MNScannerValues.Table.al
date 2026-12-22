namespace BradFullwood.MobileNAV.Configuration;

/// <summary>One set of values a scanner sends its barcodes with. MULTISOFT's guides give some scanners more than one set to try.</summary>
table 77837 "BJF MN Scanner Values"
{
    Access = Internal;
    Caption = 'MobileNAV Scanner Values';
    DataClassification = SystemMetadata;
    TableType = Temporary;

    fields
    {
        field(1; "Line No."; Integer)
        {
            Caption = 'Order';
            ToolTip = 'Specifies the order in which MULTISOFT''s guide says to try the values.';
        }
        field(2; "Intent Action"; Text[250])
        {
            Caption = 'Intent Action';
            ToolTip = 'Specifies the intent action the scanner sends a barcode with.';
        }
        field(3; "Intent Category"; Text[250])
        {
            Caption = 'Intent Category';
            ToolTip = 'Specifies the intent category the scanner sends a barcode with.';
        }
        field(4; "Data Id"; Text[250])
        {
            Caption = 'Data Id';
            ToolTip = 'Specifies the name of the value that holds the barcode.';
        }
    }

    keys
    {
        key(PK; "Line No.")
        {
            Clustered = true;
        }
    }
}
