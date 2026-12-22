namespace BradFullwood.MobileNAV.Configuration;

/// <summary>What a line of the scanner document is. The report layout shows each kind in its own way and reads the ordinal.</summary>
enum 77837 "BJF MN Scanner Line Kind"
{
    Access = Internal;
    Extensible = false;

    value(0; " ")
    {
        Caption = ' ', Locked = true;
    }
    value(1; Heading)
    {
        Caption = 'Heading';
    }
    value(2; Step)
    {
        Caption = 'Step';
    }
    value(3; Setting)
    {
        Caption = 'Setting';
    }
    value(4; "QR Code")
    {
        Caption = 'QR Code';
    }
    value(5; Note)
    {
        Caption = 'Note';
    }
}
