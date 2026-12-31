namespace BradFullwood.MobileNAV.Example;

using BradFullwood.MobileNAV.Configuration;

/// <summary>
/// Both Doctor entry points execute the Example check, provider and caption subscriber.
/// Service Setup access belongs to the caller’s assigned roles.
/// </summary>
permissionsetextension 50101 "Example Doctor" extends "BJF MN Configuration"
{
    Permissions =
        codeunit "Example Captions" = X,
        codeunit "Example MN Provider" = X,
        codeunit "Example Preflight" = X;
}
