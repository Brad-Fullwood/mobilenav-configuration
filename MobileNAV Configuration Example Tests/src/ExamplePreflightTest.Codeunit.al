namespace BradFullwood.MobileNAV.Example.Tests;

using BradFullwood.MobileNAV.Configuration;
using BradFullwood.MobileNAV.Example;

/// <summary>Exercise the Doctor decisions without installing packages, changing companies or writing setup.</summary>
codeunit 50164 "Example Preflight Test"
{
    Subtype = Test;
    Access = Internal;

    [Test]
    procedure DependencyBoundaries()
    begin
        if (this.Check.DependencyProblem('Demo', '', '4.6.0.0') = '') or
           (this.Check.DependencyProblem('Demo', '4.5.99.0', '4.6.0.0') = '') or
           (this.Check.DependencyProblem('Demo', '4.6.0.0', '4.6.0.0') <> '') or
           (this.Check.DependencyProblem('Demo', '4.10.0.0', '4.6.0.0') <> '') then
            Error(this.DependencyErr);
    end;

    [Test]
    procedure MissingOrPartialBaseSetup()
    var
        TempGeneral: Record "MobileNAV Master Data" temporary;
        Severity: Enum "BJF Diagnostic Severity";
    begin
        if this.Check.CompanyProblem(false, true, TempGeneral, Severity) = '' then
            Error(this.SetupErr);
        if Severity <> Severity::Blocker then
            Error(this.SetupErr);
        if this.Check.CompanyProblem(true, false, TempGeneral, Severity) = '' then
            Error(this.SetupErr);
        if Severity <> Severity::Blocker then
            Error(this.SetupErr);
    end;

    [Test]
    procedure CustomLoginIsCompanySpecific()
    var
        TempNorth: Record "MobileNAV Master Data" temporary;
        TempSouth: Record "MobileNAV Master Data" temporary;
        Severity: Enum "BJF Diagnostic Severity";
    begin
        TempNorth."Authentication Type" := TempNorth."Authentication Type"::O365;
        TempSouth."Authentication Type" := TempSouth."Authentication Type"::O365;
        TempNorth."O365 App ID" := 'demo';
        if this.Check.CompanyProblem(true, true, TempNorth, Severity) = '' then
            Error(this.LoginErr);
        if Severity <> Severity::Warning then
            Error(this.LoginErr);
        if this.Check.CompanyProblem(true, true, TempSouth, Severity) <> '' then
            Error(this.LoginErr);
        TempNorth."O365 Tenant ID" := 'demo';
        TempNorth."O365 Redirect URI" := 'https://example.invalid/login';
        TempNorth."O365 App ID URI" := 'https://example.invalid/app';
        if this.Check.CompanyProblem(true, true, TempNorth, Severity) <> '' then
            Error(this.LoginErr);
    end;

    var
        Check: Codeunit "Example Preflight";
        DependencyErr: Label 'Only missing or older dependencies should block the Example.';
        SetupErr: Label 'Missing services or General master data must block handover.';
        LoginErr: Label 'Only the company with incomplete custom O365 settings should receive a warning.';
}
