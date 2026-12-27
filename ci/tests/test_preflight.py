"""Offline contract between the Example's Doctor check, manifests and handover guide."""
import json
from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[2]
EXAMPLE = ROOT / "MobileNAV Configuration Example"
FRAMEWORK = ROOT / "MobileNAV Configuration"
PROVIDER = EXAMPLE / "src/Provider"
DIAGNOSTICS = FRAMEWORK / "src/Diagnostics/Framework"


def manifest(app):
    return json.loads((app / "app.json").read_text())


class ExamplePreflight(unittest.TestCase):
    def test_dependency_floors(self):
        source = (PROVIDER / "ExamplePreflight.Codeunit.al").read_text()
        for dep in manifest(EXAMPLE)["dependencies"]:
            with self.subTest(app=dep["name"]):
                self.assertIn(f"'{dep['id']}', '{dep['version']}'", source)
        framework = manifest(FRAMEWORK)
        minimum = next(d["version"] for d in manifest(EXAMPLE)["dependencies"]
                       if d["id"] == framework["id"])
        self.assertGreaterEqual(tuple(map(int, framework["version"].split("."))),
                                tuple(map(int, minimum.split("."))))

    def test_build_guide_uses_manifest(self):
        guide = (EXAMPLE / "README.md").read_text()
        for dep in manifest(EXAMPLE)["dependencies"]:
            self.assertIn(f"{dep['name']} {dep['version']}", guide)
        self.assertIn("version 4.6.0.0 or later", guide)
        self.assertIn("Run all diagnostics", guide)
        self.assertIn("Example preflight", guide)

    def test_doctor_coverage(self):
        extension = (PROVIDER / "ExampleDiagnostics.EnumExt.al").read_text()
        self.assertIn('Implementation = "BJF Diagnostic Check" = "Example Preflight"', extension)
        runner = (DIAGNOSTICS / "DiagnosticsRunner.Codeunit.al").read_text()
        self.assertIn('Enum::"BJF Diagnostic Check Type".Ordinals()', runner)
        for name in ("Config Services", "Config Profiles", "Config Apply State", "Config Background Job"):
            self.assertIn(f'CheckTypes.Add(Enum::"BJF Diagnostic Check Type"::"{name}")', runner)

    def test_provider_validation_and_fixture_registration(self):
        source = (PROVIDER / "ExamplePreflight.Codeunit.al").read_text()
        self.assertIn('ProviderAssert.ProviderIsValid(Enum::"BJF MN Config Provider"::Example, Problems)', source)
        tests = ROOT / "MobileNAV Configuration Example Tests"
        runner = (tests / "src/ExampleTestRunner.Codeunit.al").read_text()
        self.assertIn('this.RunTest(Codeunit::"Example Preflight Test")', runner)
        for app, name in ((EXAMPLE, "Example Preflight"), (tests, "Example Preflight Test")):
            permissions = next((app / "permissions").glob("*.PermissionSet.al")).read_text()
            self.assertIn(f'codeunit "{name}" = X', permissions)
