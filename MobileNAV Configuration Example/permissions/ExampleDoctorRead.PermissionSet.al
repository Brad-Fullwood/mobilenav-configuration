namespace BradFullwood.MobileNAV.Example;

/// <summary>
/// Service Setup belongs to MobileNAV, so the extension cannot grant it directly.
/// Only the framework's lookup needs to read the service rows on behalf of Doctor.
/// </summary>
permissionset 50102 "Example Doctor Read"
{
    Assignable = false;
    Caption = 'Example Doctor service read', MaxLength = 30;
    Permissions = tabledata "MobileNAV Service Setup" = r;
}
