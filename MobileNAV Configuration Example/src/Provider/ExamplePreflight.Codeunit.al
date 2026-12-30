namespace BradFullwood.MobileNAV.Example;

using BradFullwood.MobileNAV.Configuration;

/// <summary>The catalog version check does not cover the Example's dependencies or a partially configured company.</summary>
codeunit 50107 "Example Preflight" implements "BJF Diagnostic Check"
{
    Permissions = tabledata "BJF Diagnostic Finding" = r,
                  tabledata "MobileNAV Master Data" = r;

    /// <summary>Checks installed dependencies, the Example declaration and current company setup.</summary>
    /// <param name="Finding">Receives each problem without applying fixes.</param>
    procedure RunCheck(var Finding: Record "BJF Diagnostic Finding")
    var
        MasterData: Record "MobileNAV Master Data";
        ProviderAssert: Codeunit "BJF MN Provider Assert";
        Problems: List of [Text];
        HasServices: Boolean;
        HasGeneral: Boolean;
        Severity: Enum "BJF Diagnostic Severity";
        Problem: Text;
    begin
        this.CheckDependency(Finding, 'MobileNAV Configuration', '8943817b-00dd-4a15-b70a-209b96da80e2', '4.6.0.0');
        this.CheckDependency(Finding, 'MobileNAV', 'fd09b53c-ff32-4d9c-91ce-6a82a87b8c9c', '11.0.0.0');

        if not ProviderAssert.ProviderIsValid(Enum::"BJF MN Config Provider"::Example, Problems) then
            foreach Problem in Problems do
                Finding.Add(Finding."Check Type"::"Example Preflight", Finding.Severity::Blocker, Problem);

        if not this.CheckSetupRead(this.TryReadServices(HasServices), Finding) then
            exit;

        // GetStatus also reads licensing. Only inspect General when base services exist.
        if HasServices then begin
            if not this.CheckSetupRead(MasterData.ReadPermission(), Finding) then
                exit;
            MasterData.SetLoadFields("Authentication Type", "O365 App ID", "O365 Tenant ID", "O365 Redirect URI", "O365 App ID URI");
            HasGeneral := MasterData.Get(MasterData.Type::General, '', 0, '', MasterData.Area::Normal);
        end;
        Problem := this.CompanyProblem(HasServices, HasGeneral, MasterData, Severity);
        if Problem <> '' then
            Finding.Add(Finding."Check Type"::"Example Preflight", Severity, StrSubstNo(this.CompanyMsg, CompanyName(), Problem));
    end;

    /// <summary>The runner does not return findings. Read only the current user's Example results in this company.</summary>
    /// <param name="FindingFormat">Localised format for a severity and message.</param>
    /// <param name="Results">Receives the warnings and blockers.</param>
    /// <returns>True when the runner recorded a result, including an Info row for a pass.</returns>
    internal procedure CollectResults(FindingFormat: Text; var Results: TextBuilder): Boolean
    var
        Finding: Record "BJF Diagnostic Finding";
    begin
        Finding.SetRange("User ID", UserId());
        Finding.SetRange("Check Type", Enum::"BJF Diagnostic Check Type"::"Example Preflight");
        Finding.SetLoadFields(Finding.Severity, Finding.Message);
        if not Finding.FindSet() then
            exit(false);
        repeat
            if Finding.Severity <> Finding.Severity::Info then
                Results.AppendLine(StrSubstNo(FindingFormat, Format(Finding.Severity), Finding.Message));
        until Finding.Next() = 0;
        exit(true);
    end;

    // Only the delegated lookup runs with the service lookup codeunit's indirect permission.
    [TryFunction]
    local procedure TryReadServices(var HasServices: Boolean)
    var
        Application: Codeunit "BJF MN Config Application";
    begin
        HasServices := Application.MobileNAVIsConfigured();
    end;

    /// <summary>Keep a failed setup check separate from missing company data.</summary>
    /// <param name="Succeeded">Whether the service lookup succeeded or General can be read.</param>
    /// <param name="Finding">Receives a blocker when setup cannot be verified.</param>
    /// <returns>True when the check can continue.</returns>
    procedure CheckSetupRead(Succeeded: Boolean; var Finding: Record "BJF Diagnostic Finding"): Boolean
    begin
        if Succeeded then
            exit(true);
        Finding.Add(Finding."Check Type"::"Example Preflight", Finding.Severity::Blocker, StrSubstNo(this.CompanyMsg, CompanyName(), this.ServiceAccessMsg));
        exit(false);
    end;

    // BC enforces dependencies on install. Doctor needs the installed version for the handover record.
    local procedure CheckDependency(var Finding: Record "BJF Diagnostic Finding"; AppName: Text; IdText: Text; Minimum: Text)
    var
        AppInfo: ModuleInfo;
        AppId: Guid;
        Installed: Text;
        Problem: Text;
    begin
        Evaluate(AppId, IdText);
        if NavApp.GetModuleInfo(AppId, AppInfo) then
            Installed := Format(AppInfo.AppVersion());
        Problem := this.DependencyProblem(AppName, Installed, Minimum);
        if Problem <> '' then
            Finding.Add(Finding."Check Type"::"Example Preflight", Finding.Severity::Blocker, Problem);
    end;

    /// <summary>Compare a prospective package as well as an installed module, without installing it.</summary>
    /// <param name="AppName">Dependency name shown in the finding.</param>
    /// <param name="Installed">Package version, or blank when missing.</param>
    /// <param name="Minimum">Minimum version from the Example manifest.</param>
    /// <returns>The dependency problem, or blank for a compatible package.</returns>
    procedure DependencyProblem(AppName: Text; Installed: Text; Minimum: Text): Text
    begin
        if Installed = '' then
            exit(StrSubstNo(this.MissingMsg, AppName, Minimum));
        if Version.Create(Installed) < Version.Create(Minimum) then
            exit(StrSubstNo(this.OlderMsg, AppName, Installed, Minimum));
        exit('');
    end;

    /// <summary>MobileNAVIsConfigured tests services only. Check General separately, including custom O365 setup.</summary>
    /// <param name="HasServices">Whether the company has base services.</param>
    /// <param name="HasGeneral">Whether the General row exists.</param>
    /// <param name="MasterData">General settings for this company.</param>
    /// <param name="Severity">Severity of the returned finding.</param>
    /// <returns>The setup problem, or blank if no problem was found.</returns>
    procedure CompanyProblem(HasServices: Boolean; HasGeneral: Boolean; MasterData: Record "MobileNAV Master Data"; var Severity: Enum "BJF Diagnostic Severity"): Text
    begin
        Severity := Severity::Blocker;
        if not HasServices then
            exit(this.ServicesMsg);
        if not HasGeneral then
            exit(this.GeneralMsg);
        Severity := Severity::Warning;
        if this.IncompleteCustomLogin(MasterData) then
            exit(this.LoginMsg);
        exit('');
    end;

    // MobileNAV can supply defaults without a custom app ID. Only check explicit O365 settings.
    local procedure IncompleteCustomLogin(MasterData: Record "MobileNAV Master Data"): Boolean
    begin
        if (MasterData."Authentication Type" = MasterData."Authentication Type"::O365) and (MasterData."O365 App ID" <> '') then
            exit((MasterData."O365 Tenant ID" = '') or (MasterData."O365 Redirect URI" = '') or (MasterData."O365 App ID URI" = ''));
        exit(false);
    end;

    /// <summary>Rejects automatic changes to packages or company settings.</summary>
    /// <param name="Finding">The selected preflight finding.</param>
    procedure ApplyFix(var Finding: Record "BJF Diagnostic Finding")
    begin
        Error(this.NoAutomaticFixErr);
    end;

    var
        MissingMsg: Label '%1 is missing. Check the dependency package and confirm version %2 or later.', Comment = '%1 = app, %2 = minimum version';
        OlderMsg: Label '%1 is at %2. Select version %3 or later before handover.', Comment = '%1 = app, %2 = installed version, %3 = minimum version';
        CompanyMsg: Label '%1: %2', Comment = '%1 = company, %2 = setup problem';
        ServiceAccessMsg: Label 'Could not verify company setup. Ask the administrator to check the Doctor account’s read access to MobileNAV Service Setup and MobileNAV Master Data, then rerun diagnostics.';
        ServicesMsg: Label 'No base services. Run the MobileNAV Setup Wizard before applying the Example.';
        GeneralMsg: Label 'Services exist without General master data. Review the MobileNAV Setup Wizard before applying the Example.';
        LoginMsg: Label 'Custom O365 setup is incomplete. Confirm the tenant ID, redirect URI and app ID URI with the administrator before handover.';
        NoAutomaticFixErr: Label 'This finding has no automatic fix.';
}
