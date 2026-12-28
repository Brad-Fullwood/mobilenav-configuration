namespace BradFullwood.MobileNAV.Example;

using BradFullwood.MobileNAV.Configuration;
using System.Agents;
using System.Environment.Configuration;

/// <summary>Run the Example check without opening Doctor, which runs other service checks first.</summary>
pageextension 50102 "Example Assisted Setup" extends "Assisted Setup"
{
    actions
    {
        addlast(Processing)
        {
            action(RunExamplePreflight)
            {
                AccessByPermission = codeunit "Example Preflight" = X;
                ApplicationArea = All;
                Caption = 'Run Example preflight';
                Image = TestReport;
                Scope = Page;
                ToolTip = 'Check the MobileNAV Example in this company without starting a setup guide or applying configuration.';
                Visible = this.ShowPreflight;

                trigger OnAction()
                var
                    Runner: Codeunit "BJF Diagnostics Runner";
                    CheckTypes: List of [Enum "BJF Diagnostic Check Type"];
                begin
                    if not this.ShowPreflight then
                        exit;
                    CheckTypes.Add(Enum::"BJF Diagnostic Check Type"::"Example Preflight");
                    Runner.Run(CheckTypes);
                    this.ShowResults();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        AgentSession: Codeunit "Agent Session";
        AgentProvider: Enum "Agent Metadata Provider";
    begin
        this.ShowPreflight := GuiAllowed() and (UserId() <> '') and not AgentSession.IsAgentSession(AgentProvider);
    end;

    local procedure ShowResults()
    var
        Finding: Record "BJF Diagnostic Finding";
        Results: TextBuilder;
    begin
        Finding.SetRange("User ID", UserId());
        Finding.SetRange("Check Type", Enum::"BJF Diagnostic Check Type"::"Example Preflight");
        // The runner writes an Info row on success. No rows cannot confirm a completed check.
        if not Finding.FindSet() then begin
            Message(this.NotRunMsg);
            exit;
        end;
        repeat
            if Finding.Severity <> Finding.Severity::Info then
                Results.AppendLine(StrSubstNo(this.FindingMsg, Format(Finding.Severity), Finding.Message));
        until Finding.Next() = 0;
        if Results.Length() = 0 then
            Message(this.PassedMsg)
        else
            Message(this.ResultsMsg, Results.ToText());
    end;

    var
        ShowPreflight: Boolean;
        NotRunMsg: Label 'No Example preflight result was recorded. Check your permissions and run the check again.';
        PassedMsg: Label 'Example preflight completed with no blockers or warnings.';
        ResultsMsg: Label 'Example preflight\%1', Comment = '%1 = findings for the current user';
        FindingMsg: Label '[%1] %2', Comment = '%1 = severity, %2 = finding';
}
