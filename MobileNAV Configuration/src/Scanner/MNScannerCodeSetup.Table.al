namespace BradFullwood.MobileNAV.Configuration;

/// <summary>The scanner and the login options of the MobileNAV Scanner Login Codes card. The card holds one temporary row.</summary>
table 77838 "BJF MN Scanner Code Setup"
{
    Access = Internal;
    Caption = 'MobileNAV Scanner Code Setup';
    DataClassification = SystemMetadata;
    TableType = Temporary;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            AllowInCustomizations = Never;
            Caption = 'Entry No.';
            ToolTip = 'Specifies the key of the one row the card holds.';
        }
        field(2; "Scanner Name"; Text[100])
        {
            Caption = 'Scanner';
            ToolTip = 'Specifies the scanner the codes are for. Choose it from the list of devices MULTISOFT has tested with MobileNAV.';
        }
        field(3; "Setup Id"; Code[30])
        {
            AllowInCustomizations = Never;
            Caption = 'Setup';
            ToolTip = 'Specifies the setup of the scanner list the scanner uses.';
        }
        field(4; "Scanner Mode"; Enum "BJF MN Scanner Mode")
        {
            Caption = 'Barcode Mode';
            ToolTip = 'Specifies the barcode mode the code sets in MobileNAV.';
        }
        field(5; "Intent Action"; Text[250])
        {
            Caption = 'Intent Action';
            ToolTip = 'Specifies the intent action. The scanner and MobileNAV must have the same value, and the document prints it for both.';
        }
        field(6; "Intent Category"; Text[250])
        {
            Caption = 'Intent Category';
            ToolTip = 'Specifies the intent category. Most scanners leave it empty.';
        }
        field(7; "Data Id"; Text[250])
        {
            Caption = 'Data Id';
            ToolTip = 'Specifies the name of the value the scanner puts the barcode in.';
        }
        field(8; "Save Password"; Boolean)
        {
            Caption = 'Save Password';
            ToolTip = 'Specifies whether MobileNAV keeps the user signed in on the device.';
        }
        field(9; "Read-Only Login"; Boolean)
        {
            Caption = 'Read-Only Login';
            ToolTip = 'Specifies whether the login configuration on the device is locked for changes.';
        }
        field(10; "Guide URL"; Text[250])
        {
            Caption = 'MULTISOFT Guide';
            ExtendedDatatype = URL;
            ToolTip = 'Specifies the address of the MULTISOFT guide the scanner''s settings come from.';
        }
        field(11; "Guide Date"; Text[10])
        {
            AllowInCustomizations = Never;
            Caption = 'Guide Date';
            ToolTip = 'Specifies the year and month of the MULTISOFT guide.';
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
    }
}
