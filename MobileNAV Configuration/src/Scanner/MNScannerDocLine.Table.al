namespace BradFullwood.MobileNAV.Configuration;

/// <summary>A line of the scanner document, in print order. Codeunit "BJF MN Scanner Document" writes the lines and the report prints them.</summary>
table 77840 "BJF MN Scanner Doc. Line"
{
    Access = Internal;
    Caption = 'MobileNAV Scanner Document Line';
    DataClassification = OrganizationIdentifiableInformation;
    TableType = Temporary;

    fields
    {
        field(1; "Line No."; Integer)
        {
            AllowInCustomizations = Never;
            Caption = 'Line No.';
            ToolTip = 'Specifies the print order.';
        }
        field(2; "Page Group"; Integer)
        {
            Caption = 'Page Group';
            ToolTip = 'Specifies the block the line prints in. Each block starts on a new page.';
        }
        field(3; Kind; Enum "BJF MN Scanner Line Kind")
        {
            Caption = 'Kind';
            ToolTip = 'Specifies how the line prints.';
        }
        field(4; "Step No."; Integer)
        {
            BlankZero = true;
            Caption = 'Step No.';
            ToolTip = 'Specifies the number of the step under its heading.';
        }
        field(5; Content; Text[500])
        {
            Caption = 'Content';
            ToolTip = 'Specifies the text of the line, or the name of the setting.';
        }
        field(6; "Setting Value"; Text[250])
        {
            Caption = 'Setting Value';
            ToolTip = 'Specifies the value of the setting.';
        }
        field(7; "QR Code"; Blob)
        {
            Caption = 'QR Code';
            Subtype = Bitmap;
            ToolTip = 'Specifies the picture of the login code.';
        }
        field(8; "Section No."; Integer)
        {
            Caption = 'Section No.';
            ToolTip = 'Specifies the heading the line belongs to. The report keeps a heading and its lines on one page.';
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
