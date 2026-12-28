namespace BradFullwood.MobileNAV.Example;

using BradFullwood.MobileNAV.Configuration;

/// <summary>Run the Example check without opening Doctor, which runs other service checks first.</summary>
pageextension 50102 "Example Doctor Checks" extends "BJF MN Doctor Checks"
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
                ToolTip = 'Run only the MobileNAV Example check for this company. No check selection or configuration change is required.';
                Visible = ShowPreflight;

                trigger OnAction()
                var
                    Runner: Codeunit "BJF Diagnostics Runner";
                    CheckTypes: List of [Enum "BJF Diagnostic Check Type"];
                begin
                    if not ShowPreflight then
                        exit;
                    CheckTypes.Add(Enum::"BJF Diagnostic Check Type"::"Example Preflight");
                    Runner.Run(CheckTypes);
                    this.ShowResults();
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        ShowPreflight := GuiAllowed() and (CurrentClientType() = ClientType::Web) and (UserId() <> '');
    end;

    local procedure ShowResults()
    var
        Finding: Record "BJF Diagnostic Finding";
        Results: TextBuilder;
    begin
        Finding.SetRange("User ID", UserId());
        Finding.SetRange("Check Type", Enum::"BJF Diagnostic Check Type"::"Example Preflight");
        Finding.SetLoadFields(Finding.Severity, Finding.Message);
        // The runner writes an Info row on success. No rows cannot confirm a completed check.
        if not Finding.FindSet() then begin
            Message(NotRunMsg);
            exit;
        end;
        repeat
            if Finding.Severity <> Finding.Severity::Info then
                Results.AppendLine(StrSubstNo(FindingMsg, Format(Finding.Severity), Finding.Message));
        until Finding.Next() = 0;
        if Results.Length() = 0 then
            Message(PassedMsg)
        else
            Message(ResultsMsg, Results.ToText());
    end;

    var
        ShowPreflight: Boolean;
        NotRunMsg: Label 'No Example preflight result was recorded. Check your permissions and run the check again.';
        PassedMsg: Label 'Example preflight completed with no blockers or warnings.';
        ResultsMsg: Label 'Example preflight\%1', Comment = '%1 = findings for the current user';
        FindingMsg: Label '[%1] %2', Comment = '%1 = severity, %2 = finding';
}
