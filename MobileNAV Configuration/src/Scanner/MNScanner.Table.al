namespace BradFullwood.MobileNAV.Configuration;

/// <summary>A scanner the user can choose, loaded from the scanner list the app ships.</summary>
table 77836 "BJF MN Scanner"
{
    Access = Internal;
    Caption = 'MobileNAV Scanner';
    DataClassification = SystemMetadata;
    TableType = Temporary;

    fields
    {
        field(1; Name; Text[100])
        {
            Caption = 'Scanner';
            NotBlank = true;
            ToolTip = 'Specifies the manufacturer and model of the scanner.';
        }
        field(2; Manufacturer; Text[50])
        {
            Caption = 'Manufacturer';
            ToolTip = 'Specifies the manufacturer of the scanner.';
        }
        field(3; "Setup Id"; Code[30])
        {
            AllowInCustomizations = Never;
            Caption = 'Setup';
            ToolTip = 'Specifies the setup the scanner shares with other models of the same make.';
        }
        field(4; "Scanner Mode"; Enum "BJF MN Scanner Mode")
        {
            Caption = 'Barcode Mode';
            ToolTip = 'Specifies the barcode mode MobileNAV uses for the scanner.';
        }
        field(5; "Guide Date"; Text[10])
        {
            Caption = 'Guide Date';
            ToolTip = 'Specifies the year and month of the MULTISOFT guide the settings come from. Empty means there is no guide.';
        }
        field(6; "Guide URL"; Text[250])
        {
            Caption = 'Guide';
            ExtendedDatatype = URL;
            ToolTip = 'Specifies the address of the MULTISOFT guide the settings come from.';
        }
    }

    keys
    {
        key(PK; Name)
        {
            Clustered = true;
        }
    }

    fieldgroups
    {
        fieldgroup(DropDown; Name, "Scanner Mode", "Guide Date")
        {
        }
    }
}
