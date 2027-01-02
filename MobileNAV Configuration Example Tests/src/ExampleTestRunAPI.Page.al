namespace BradFullwood.MobileNAV.Example.Tests;

#pragma warning disable LC0063 // API names are the contract: camelCase, read by mnconfig.py.
/// <summary>
/// Runs the example's tests and returns one row per test method. A GET on testResults runs every test
/// codeunit and answers the rows. With $filter=codeunitId eq 50153 only that test codeunit runs. The rows
/// are temporary, so a POST could return one row only: the run happens when the rows are read.
/// Route: api/bjf/mobilenavtests/v1.0/companies({id})/testResults.
/// </summary>
page 50157 "Example Test Run API"
{
    APIGroup = 'mobilenavtests';
    APIPublisher = 'bjf';
    APIVersion = 'v1.0';
    Caption = 'Example Test Run';
    // The run commits through the emulator (its tests call Respond), so it must not read from a read-only replica.
    DataAccessIntent = ReadWrite;
    DeleteAllowed = false;
    Editable = false;
    EntityCaption = 'Example Test Result';
    EntityName = 'testResult';
    EntitySetCaption = 'Example Test Results';
    EntitySetName = 'testResults';
    Extensible = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    ODataKeyFields = "Line No.";
    PageType = API;
    SourceTable = "Example Test Result";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Results)
            {
                field(lineNo; Rec."Line No.") { }
                field(codeunitId; Rec."Codeunit Id") { }
                field(codeunitName; Rec."Codeunit Name") { }
                field(methodName; Rec."Method Name") { }
                field(success; Rec.Success) { }
                field(errorText; Rec."Error Text") { }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Runner: Codeunit "Example Test Runner";
        RunCodeunitId: Integer;
    begin
        if not this.RunDone then begin
            this.RunDone := true;
            // Only the unfiltered GET requests all tests.
            if Rec.HasFilter() then begin
                if Rec.GetFilter("Codeunit Id") = '' then
                    Error(this.SingleCodeunitErr);
                RunCodeunitId := Rec.GetRangeMin("Codeunit Id");
                if (RunCodeunitId <= 0) or (RunCodeunitId <> Rec.GetRangeMax("Codeunit Id")) then
                    Error(this.SingleCodeunitErr);
                this.CheckOnlyCodeunitFilter(RunCodeunitId);
                Runner.SetCodeunitId(RunCodeunitId);
            end else
                Runner.SetRunAll();
            Runner.Run();
            Runner.CopyResults(Rec);
        end;
        exit(Rec.Find(Which));
    end;

    // GetRangeMin/Max reject non-ranges but miss extra filters that hide results.
    // Compare with SetRange and check the remaining filters without changing Rec.
    local procedure CheckOnlyCodeunitFilter(CodeunitId: Integer)
    var
        TempFilters: Record "Example Test Result" temporary;
    begin
        TempFilters.CopyFilters(Rec);
        TempFilters.FilterGroup(Rec.FilterGroup());
        TempFilters.SetRange("Codeunit Id", CodeunitId);
        if Rec.GetFilter("Codeunit Id") <> TempFilters.GetFilter("Codeunit Id") then
            Error(this.SingleCodeunitErr);
        TempFilters.SetRange("Codeunit Id");
        if TempFilters.HasFilter() then
            Error(this.SingleCodeunitErr);
    end;

    var
        RunDone: Boolean;
        SingleCodeunitErr: Label 'Filter testResults by one positive codeunit ID, for example codeunitId eq 50150.';
}
