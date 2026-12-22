namespace BradFullwood.MobileNAV.Configuration;

/// <summary>
/// The barcode modes a login code can set on the device. The ordinals are the numbers the MobileNAV Android app
/// stores in its scanner mode setting, so they go into the code as they are. The app reads 0 as off, and no scanner in the list uses it.
/// </summary>
enum 77836 "BJF MN Scanner Mode"
{
    Access = Internal;
    Extensible = false;

    value(0; " ")
    {
        Caption = ' ', Locked = true;
    }
    value(1; "Device-specific")
    {
        Caption = 'Device-specific';
    }
    value(3; Camera)
    {
        Caption = 'Camera';
    }
    value(4; "Socket Mobile")
    {
        Caption = 'SocketMobile';
    }
}
