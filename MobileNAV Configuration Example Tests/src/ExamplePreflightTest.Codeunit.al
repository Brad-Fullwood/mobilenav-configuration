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
    procedure SuccessfulSetupReadContinues()
    var
        TempFinding: Record "BJF Diagnostic Finding" temporary;
    begin
        if not this.Check.CheckSetupRead(true, TempFinding) or not TempFinding.IsEmpty() then
            Error(this.AccessErr);
    end;

    [Test]
    procedure FailedSetupReadBlocksHandover()
    var
        TempFinding: Record "BJF Diagnostic Finding" temporary;
    begin
        if this.Check.CheckSetupRead(false, TempFinding) then
            Error(this.AccessErr);
        if not TempFinding.FindFirst() then
            Error(this.AccessErr);
        if (TempFinding."Check Type" <> TempFinding."Check Type"::"Example Preflight") or
           (TempFinding.Severity <> TempFinding.Severity::Blocker) or TempFinding.Fixable then
            Error(this.AccessErr);
        this.AssertAdvice(TempFinding.Message, StrSubstNo(this.CompanyTok, CompanyName(), this.ServiceAccessEnTok),
                          StrSubstNo(this.CompanyTok, CompanyName(), this.ServiceAccessDeTok));
    end;

    [Test]
    procedure MissingOrPartialBaseSetup()
    begin
        this.AssertMissingSetup(false, false, this.ServicesEnTok, this.ServicesDeTok);
        this.AssertMissingSetup(false, true, this.ServicesEnTok, this.ServicesDeTok);
        this.AssertMissingSetup(true, false, this.GeneralEnTok, this.GeneralDeTok);
    end;

    local procedure AssertMissingSetup(HasServices: Boolean; HasGeneral: Boolean; English: Text; German: Text)
    var
        TempGeneral: Record "MobileNAV Master Data" temporary;
        Severity: Enum "BJF Diagnostic Severity";
        Problem: Text;
    begin
        Problem := this.Check.CompanyProblem(HasServices, HasGeneral, TempGeneral, Severity);
        if Severity <> Severity::Blocker then
            Error(this.SetupErr);
        this.AssertAdvice(Problem, English, German);
    end;

    local procedure AssertAdvice(Problem: Text; English: Text; German: Text)
    begin
        if (Problem <> English) and (Problem <> German) then
            Error(this.SetupErr);
    end;

    [Test]
    procedure InvalidDeclarationBlocksHandover()
    var
        TempFinding: Record "BJF Diagnostic Finding" temporary;
        InvalidDeclaration: Codeunit "Example Invalid Declaration";
        DiagnosticCheck: Interface "BJF Diagnostic Check";
    begin
        // Use the same enum dispatch as RunAll without replacing any user's persisted findings.
        DiagnosticCheck := Enum::"BJF Diagnostic Check Type"::"Example Preflight";
        BindSubscription(InvalidDeclaration);
        DiagnosticCheck.RunCheck(TempFinding);
        UnbindSubscription(InvalidDeclaration);

        TempFinding.Reset();
        TempFinding.SetRange("Check Type", Enum::"BJF Diagnostic Check Type"::"Example Preflight");
        TempFinding.SetRange(Severity, Enum::"BJF Diagnostic Severity"::Blocker);
        TempFinding.SetRange(Fixable, false);
        TempFinding.SetRange(Message, StrSubstNo(this.MissingPageMsg, 1999999999));
        if TempFinding.IsEmpty() then
            Error(this.DeclarationErr);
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
        CompanyTok: Label '%1: %2', Locked = true, Comment = '%1 = company, %2 = setup problem';
        ServicesEnTok: Label 'No base services. Run the MobileNAV Setup Wizard before applying the Example.', Locked = true;
        ServicesDeTok: Label 'Die Basisdienste fehlen. Führen Sie den MobileNAV-Einrichtungsassistenten aus, bevor Sie die Beispielkonfiguration anwenden.', Locked = true;
        GeneralEnTok: Label 'Services exist without General master data. Review the MobileNAV Setup Wizard before applying the Example.', Locked = true;
        GeneralDeTok: Label 'Dienste sind vorhanden, aber die allgemeinen Stammdaten fehlen. Prüfen Sie vor dem Anwenden der Beispielkonfiguration die Einstellungen im MobileNAV-Einrichtungsassistenten.', Locked = true;
        ServiceAccessEnTok: Label 'Could not verify company setup. Ask the administrator to check the Doctor account’s read access to MobileNAV Service Setup and MobileNAV Master Data, then rerun diagnostics.', Locked = true;
        ServiceAccessDeTok: Label 'Die Mandanteneinrichtung konnte nicht geprüft werden. Lassen Sie die Leserechte des Doctor-Kontos für MobileNAV Service Setup und MobileNAV Master Data prüfen und führen Sie die Diagnose erneut aus.', Locked = true;
        MissingPageMsg: Label 'Page %1 does not exist.', Comment = '%1 = missing fixture page id';
        DeclarationErr: Label 'The registered Example check must report the missing page as a non-fixable blocker.';
        DependencyErr: Label 'Only missing or older dependencies should block the Example.';
        AccessErr: Label 'Only an unsuccessful setup check should produce a non-fixable verification blocker.';
        SetupErr: Label 'The setup blocker must give the expected advice for this company.';
        LoginErr: Label 'Only the company with incomplete custom O365 settings should receive a warning.';
}
