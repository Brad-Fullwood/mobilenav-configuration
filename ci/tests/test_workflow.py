"""Run the workflow's Python step without a runner, credentials or network."""
from pathlib import Path
import subprocess
import sys
import tempfile
import textwrap
import unittest


WORKFLOW = (Path(__file__).resolve().parents[2] / ".github/workflows/configuration-ci.yml").read_text()
OFFLINE, REST = WORKFLOW.split("\n  configuration:\n")
CONFIG, LIVE = REST.split("\n  check:\n")
SCRIPT = textwrap.dedent(CONFIG.split("        shell: python\n        run: |\n")[1])
SETTINGS = {
    "BC_TENANT": "11111111-1111-4111-8111-111111111111",
    "BC_CLIENT_ID": "22222222-2222-4222-8222-222222222222",
    "BC_ENVIRONMENT": "Example_01-test",
    "BC_CLIENT_SECRET": "example-only.$()",
    "TOOLS_TOKEN": "offline-example",
}


class ConfigurationCI(unittest.TestCase):
    def validate(self, settings, expected_status):
        with tempfile.TemporaryDirectory() as directory:
            summary = Path(directory) / "summary"
            output = Path(directory) / "output"
            output.touch()
            result = subprocess.run(
                [sys.executable, "-c", SCRIPT], capture_output=True, text=True,
                env={**settings, "GITHUB_STEP_SUMMARY": str(summary), "GITHUB_OUTPUT": str(output)},
            )
            self.assertEqual(result.returncode, expected_status, result.stderr)
            self.assertEqual(result.stderr, "")
            report = summary.read_text() + result.stdout
            for value in settings.values():
                if value.strip():
                    self.assertNotIn(value, report)
            return report, output.read_text()

    def test_no_settings(self):
        report, output = self.validate(dict.fromkeys(SETTINGS, ""), 0)
        self.assertIn("skipped", report)
        self.assertEqual(output, "enabled=false\n")

    def test_complete(self):
        _, output = self.validate(SETTINGS, 0)
        self.assertEqual(output, "enabled=true\n")

    def test_each_missing_setting_blocks_live_run(self):
        for name in SETTINGS:
            with self.subTest(name=name):
                report, output = self.validate({**SETTINGS, name: ""}, 1)
                self.assertIn("::error::", report)
                self.assertIn(name, report)
                self.assertEqual(output, "")

    def test_malformed_settings(self):
        for name, value in [
            ("BC_TENANT", "invalid-tenant"),
            ("BC_CLIENT_ID", "00000000-0000-0000-0000-000000000000"),
            ("BC_ENVIRONMENT", "../Example"),
            ("TOOLS_TOKEN", "  "),
            ("BC_CLIENT_SECRET", "example\n::warning::injected"),
        ]:
            with self.subTest(name=name):
                report, output = self.validate({**SETTINGS, name: value}, 1)
                self.assertIn(name, report)
                self.assertNotIn("injected", report)
                self.assertEqual(output, "")

    def test_job_boundaries(self):
        self.assertIn("  pull_request:\n", OFFLINE)
        self.assertNotIn("pull_request_target", WORKFLOW)
        self.assertNotIn("secrets.", OFFLINE)
        self.assertNotIn("concurrency:", OFFLINE)
        self.assertNotIn("\n    if:", OFFLINE)
        self.assertIn("python -m unittest discover -s ci/tests", OFFLINE)
        self.assertIn("if: github.event.pull_request.head.repo.full_name == github.repository", CONFIG)
        self.assertNotIn("checkout@", CONFIG)
        for name in SETTINGS:
            self.assertIn(name + ": ${{ secrets." + name + " }}", CONFIG)
        self.assertIn("needs: [offline, configuration]", LIVE)
        self.assertIn("if: needs.configuration.outputs.enabled == 'true'", LIVE)
        self.assertIn("group: configuration-ci", LIVE)
        self.assertIn("cancel-in-progress: false", LIVE)
        self.assertIn("token: ${{ secrets.TOOLS_TOKEN }}", LIVE)
        self.assertIn("BC_TOOLS: ${{ github.workspace }}/tools", LIVE.split("    steps:")[0])
        self.assertIn("python ci/check.py setup", LIVE)
        self.assertIn("python ci/check.py all", LIVE)
        self.assertNotIn("continue-on-error", WORKFLOW)
