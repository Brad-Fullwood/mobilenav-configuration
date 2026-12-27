namespace BradFullwood.MobileNAV.Example;

using BradFullwood.MobileNAV.Configuration;

/// <summary>
/// Both Doctor entry points run every registered check. The framework role already reads
/// Master Data. Its service lookup needs indirect read, and the provider expands captions.
/// </summary>
permissionsetextension 50101 "Example Doctor" extends "BJF MN Configuration"
{
    Permissions =
        codeunit "Example Preflight" = X,
        codeunit "Example MN Provider" = X,
        codeunit "Example Captions" = X,
        tabledata "MobileNAV Service Setup" = r;
}
