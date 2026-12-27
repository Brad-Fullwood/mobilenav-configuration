namespace BradFullwood.MobileNAV.Example;

using BradFullwood.MobileNAV.Configuration;

/// <summary>Run all diagnostics includes app-specific checks without changing the framework's provider checks.</summary>
enumextension 50101 "Example Diagnostics" extends "BJF Diagnostic Check Type"
{
    value(50101; "Example Preflight")
    {
        Caption = 'Example preflight';
        Implementation = "BJF Diagnostic Check" = "Example Preflight";
    }
}
