"""Offline contract for the testResults API. Only an unfiltered GET selects all tests."""
from pathlib import Path
import re
import unittest


SRC = Path(__file__).resolve().parents[2] / "MobileNAV Configuration Example Tests/src"


class ProviderRun(unittest.TestCase):
    def test_no_missing_invalid_or_broad_filter_can_start_the_runner(self):
        page = (SRC / "ExampleTestRunAPI.Page.al").read_text()
        before, call, _ = page.partition("Runner.Run();")
        self.assertTrue(call)
        self.assertNotIn("RunCodeunitId := 0", before)
        # GetRangeMin/Max raise for non-range expressions, including unions.
        self.assertIn(
            'if Rec.HasFilter() then begin '
            'if Rec.GetFilter("Codeunit Id") = \'\' then Error(this.SingleCodeunitErr); '
            'RunCodeunitId := Rec.GetRangeMin("Codeunit Id"); '
            'if (RunCodeunitId <= 0) or (RunCodeunitId <> Rec.GetRangeMax("Codeunit Id")) then '
            'Error(this.SingleCodeunitErr); '
            'this.CheckOnlyCodeunitFilter(RunCodeunitId); '
            'Runner.SetCodeunitId(RunCodeunitId); end else Runner.SetRunAll();',
            " ".join(before.split()))

    def test_provider_selection(self):
        runner = (SRC / "ExampleTestRunner.Codeunit.al").read_text()
        self.assertEqual(runner.count('this.RunTest(Codeunit::"Example Provider Test");'), 1)
        self.assertIn("this.OnlyCodeunitId := CodeunitId;", runner)
        self.assertIn("if (this.OnlyCodeunitId <> 0) and (this.OnlyCodeunitId <> CodeunitId) then exit;",
                      " ".join(runner.partition("if not Codeunit.Run(CodeunitId)")[0].split()))
        provider = (SRC / "ExampleProviderTest.Codeunit.al").read_text()
        self.assertIn('codeunit 50150 "Example Provider Test"', provider)
        self.assertCountEqual(re.findall(r"\[Test\]\s+procedure (\w+)", provider), [
            "ExampleProviderIsValid", "LaterAndExistingProfilesResolve",
            "MissingFieldProfileKeepsZeros", "MissingPageProfileStopsPlan",
            "LongProfileCannotAliasMasterKey",
        ])

    def test_single_id_cannot_be_combined_with_result_filters(self):
        page = (SRC / "ExampleTestRunAPI.Page.al").read_text()
        self.assertIn(
            'local procedure CheckOnlyCodeunitFilter(SelectedId: Integer) '
            'var TempFilters: Record "Example Test Result" temporary; begin '
            'TempFilters.CopyFilters(Rec); TempFilters.FilterGroup(Rec.FilterGroup()); '
            'TempFilters.SetRange("Codeunit Id", SelectedId); '
            'if Rec.GetFilter("Codeunit Id") <> TempFilters.GetFilter("Codeunit Id") then '
            'Error(this.SingleCodeunitErr); TempFilters.SetRange("Codeunit Id"); '
            'if TempFilters.HasFilter() then Error(this.SingleCodeunitErr); '
            'end;', " ".join(page.split()))

    def test_runner_requires_explicit_selection_before_dispatch(self):
        runner = " ".join((SRC / "ExampleTestRunner.Codeunit.al").read_text().split())
        before, dispatch, after = runner.partition("this.RunTest(")
        self.assertTrue(dispatch)
        self.assertIn("if not this.SelectionMade then Error(this.SelectionErr); "
                      "this.SelectionMade := false; this.Matched := false;", before)
        self.assertIn("procedure SetCodeunitId(CodeunitId: Integer) begin "
                      "this.SelectionMade := false; if CodeunitId <= 0 then Error(this.SelectionErr); "
                      "this.OnlyCodeunitId := CodeunitId; this.SelectionMade := true; end;", after)
        self.assertIn("procedure SetRunAll() begin this.OnlyCodeunitId := 0; "
                      "this.SelectionMade := true; end;", after)
        self.assertIn("if not this.Matched then Error(this.UnknownCodeunitErr, this.OnlyCodeunitId); "
                      "end; trigger OnBeforeTestRun", after)
        self.assertIn("and (this.OnlyCodeunitId <> CodeunitId) then exit; this.Matched := true;", after)
        self.assertEqual(runner.count("Codeunit.Run("), 1)

    def test_registered_method_counts(self):
        # Exercise the dispatch list against actual AL declarations, including duplicate entries.
        runner = (SRC / "ExampleTestRunner.Codeunit.al").read_text()
        names = re.findall(r'this.RunTest\(Codeunit::"([^"]+)"\);', runner)
        tests = {}
        for path in SRC.glob("*.Codeunit.al"):
            source = path.read_text()
            if "Subtype = Test;" in source:
                number, name = re.search(r'codeunit (\d+) "([^"]+)"', source).groups()
                tests[name] = (int(number), re.findall(r"\[Test\]\s+procedure (\w+)", source))
        self.assertCountEqual(names, tests.keys())
        methods = [(tests[name][0], method) for name in names for method in tests[name][1]]
        self.assertEqual(len(methods), 52)
        self.assertEqual(len([m for number, m in methods if number == 50150]), 5)
        self.assertFalse(any(number in (-1, 0, 50156) for number, _ in methods))
