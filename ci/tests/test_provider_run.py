"""Offline contract for the testResults API. The runner uses zero for all tests."""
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
            'Error(this.SingleCodeunitErr); end; Runner.SetCodeunitId(RunCodeunitId);',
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
