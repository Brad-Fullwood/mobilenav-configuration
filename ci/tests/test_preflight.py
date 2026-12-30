"""Offline contract between the Example's Doctor check, manifests and handover guide."""
import json
import re
from pathlib import Path
import unittest
import xml.etree.ElementTree as ET


ROOT = Path(__file__).resolve().parents[2]
EXAMPLE = ROOT / "MobileNAV Configuration Example"
FRAMEWORK = ROOT / "MobileNAV Configuration"
PROVIDER = EXAMPLE / "src/Provider"
DIAGNOSTICS = FRAMEWORK / "src/Diagnostics/Framework"
ACTION = PROVIDER / "ExampleDoctorChecks.PageExt.al"


def manifest(app):
    return json.loads((app / "app.json").read_text())


def result_reader():
    source = (PROVIDER / "ExamplePreflight.Codeunit.al").read_text()
    return source.partition("internal procedure CollectResults(")[2].partition("\n    end;")[0]


class ExamplePreflight(unittest.TestCase):
    def test_doctor_checks_action_visibility(self):
        source = ACTION.read_text()
        self.assertIn('pageextension 50102 "Example Doctor Checks" extends "BJF MN Doctor Checks"', source)
        self.assertIn('AccessByPermission = codeunit "Example Preflight" = X;', source)
        self.assertIn("Visible = ShowPreflight;", source)
        self.assertNotIn("this.ShowPreflight", source)
        self.assertIn("ShowPreflight := GuiAllowed() and (CurrentClientType() = ClientType::Web) and (UserId() <> '')", source)
        self.assertRegex(re.sub(r"//[^\n]*", "", source),
                         r"if not ShowPreflight then\s+exit;\s+if not Finding\.ReadPermission\(\) then begin\s+"
                         r"Message\(NotRunMsg\);\s+exit;\s+end;\s+CheckTypes\.Add")
        self.assertNotIn("Permissions =", source)
        self.assertNotIn("System.Agents", source)
        self.assertNotIn("Agent Session", source)
        self.assertIn("Scope = Page;", source)

    def test_direct_checks_page_needs_no_setup_or_selected_row(self):
        host = (DIAGNOSTICS / "MNDoctorChecks.Page.al").read_text()
        self.assertIn('page 77815 "BJF MN Doctor Checks"', host)
        self.assertIn('SourceTable = "BJF Doctor Check";', host)
        self.assertNotIn("trigger On", host)
        self.assertNotIn("part(", host)
        self.assertNotIn("Rec.", ACTION.read_text())
        role = (FRAMEWORK / "permissions/MNConfiguration.PermissionSet.al").read_text()
        for grant in ('page "BJF MN Doctor Checks" = X', 'table "BJF Doctor Check" = X',
                      'tabledata "BJF Doctor Check" = R', 'tabledata "BJF Diagnostic Finding" = RIMD'):
            self.assertIn(grant, role)
        guide = (EXAMPLE / "README.md").read_text()
        self.assertIn("page=77815", guide)
        self.assertLess(guide.index("Run Example preflight"), guide.index("Run all diagnostics"))
        self.assertIn("before Example preflight runs", guide)

    def test_targeted_run_is_scoped_to_current_user_and_example(self):
        source = ACTION.read_text()
        reader = result_reader()
        check = 'Enum::"BJF Diagnostic Check Type"::"Example Preflight"'
        self.assertEqual(source.count("CheckTypes.Add("), 1)
        self.assertIn(f"CheckTypes.Add({check});", source)
        self.assertIn('Runner: Codeunit "BJF Diagnostics Runner";', source)
        self.assertRegex(source, r"Runner.Run\(CheckTypes\);\s+this.ShowResults\(\);")
        before_read = reader.partition("Finding.FindSet()")[0]
        self.assertIn("Finding.SetLoadFields(Finding.Severity, Finding.Message);", before_read)
        self.assertEqual(re.findall(r"Finding\.SetRange\((.+)\);", before_read),
                         ['"User ID", UserId()', f'"Check Type", {check}'])
        for forbidden in ("RunAll", "ConfigCheckTypes", "Finding.Reset", "ChangeCompany",
                          "MobileNAV Service Setup", "MobileNAV Master Data", "ApplyFix", "GetLastError"):
            self.assertNotIn(forbidden, source + reader)

    def test_finding_read_is_internal_and_read_only(self):
        action = ACTION.read_text()
        check = (PROVIDER / "ExamplePreflight.Codeunit.al").read_text()
        self.assertIn('Preflight: Codeunit "Example Preflight";', action)
        self.assertEqual(re.findall(r"Finding\.(\w+)\(", action), ["ReadPermission"])
        self.assertNotIn("InherentPermissions", action + check)
        self.assertEqual(re.findall(r'tabledata "([^"]+)" = (\w+)', check),
                         [("BJF Diagnostic Finding", "r"), ("MobileNAV Master Data", "r")])
        self.assertEqual(re.findall(r"Finding\.(\w+)\(", result_reader()),
                         ["SetRange", "SetRange", "SetLoadFields", "FindSet", "Next"])

    def test_preflight_results_distinguish_unconfirmed_pass_and_blocker(self):
        source = ACTION.read_text()
        runner = (DIAGNOSTICS / "DiagnosticsRunner.Codeunit.al").read_text()
        self.assertIn('Finding.Add(CheckTypes.Get(1), Enum::"BJF Diagnostic Severity"::Info, this.AllPassedMsg)', runner)
        self.assertRegex(result_reader(), r"if not Finding\.FindSet\(\) then\s+exit\(false\);\s+repeat\s+"
                         r"if Finding\.Severity <> Finding\.Severity::Info then\s+"
                         r"Results\.AppendLine\(StrSubstNo\(FindingFormat, Format\(Finding\.Severity\), Finding\.Message\)\);"
                         r"\s+until Finding\.Next\(\) = 0;\s+exit\(true\);")
        self.assertRegex(source, r"if not Preflight\.CollectResults\(FindingMsg, Results\) then begin\s+"
                         r"Message\(NotRunMsg\);\s+exit;\s+end;\s+if Results\.Length\(\) = 0 then")
        self.assertRegex(source, r"if Results.Length\(\) = 0 then\s+Message\(PassedMsg\)\s+else\s+"
                                 r"Message\(ResultsMsg, Results.ToText\(\)\)")

    def test_doctor_checks_translations(self):
        source = ACTION.read_text()
        texts = dict(re.findall(r"(Caption|ToolTip|\w+Msg)(?: =|: Label) '([^']+)'", source))
        self.assertEqual(set(texts), {"Caption", "ToolTip", "NotRunMsg", "PassedMsg", "ResultsMsg", "FindingMsg"})
        targets: dict[str, str] = {}
        for lang in ("g", "de-DE"):
            path = EXAMPLE / f"Translations/MobileNAV Configuration Example.{lang}.xlf"
            units: dict[str, ET.Element] = {}
            for unit in ET.parse(path).iterfind(".//{*}trans-unit"):
                if not unit.attrib["id"].startswith("PageExtension 1368957096 - "):
                    continue
                note = unit.findtext('{*}note[@from="Xliff Generator"]')
                if note is None or not note.strip():
                    self.fail(f"{path.name}: missing Xliff Generator note for {unit.attrib['id']}")
                units[note.split()[-1]] = unit
            self.assertEqual(set(units), set(texts))
            for name, unit in units.items():
                self.assertEqual(unit.attrib["al-object-target"], "Page 2175580987")
                self.assertEqual(unit.findtext("{*}source"), texts[name])
                if lang == "de-DE":
                    target = unit.findtext("{*}target")
                    if target is None or not target.strip():
                        self.fail(f"{path.name}: missing target for {name}")
                    self.assertCountEqual(re.findall(r"%\d+", texts[name]), re.findall(r"%\d+", target))
                    targets[name] = target
        self.assertIn("kein Ergebnis", targets["NotRunMsg"])
        self.assertIn("ohne blockierende Fehler", targets["PassedMsg"])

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
            permissions = "".join(p.read_text() for p in (app / "permissions").glob("*.PermissionSet.al"))
            self.assertIn(f'codeunit "{name}" = X', permissions)

    def test_framework_only_doctor_paths(self):
        # Model the framework role plus its extension only. Never borrow Example MN Config.
        base = (FRAMEWORK / "permissions/MNConfiguration.PermissionSet.al").read_text()
        extensions = [p.read_text() for p in (EXAMPLE / "permissions").glob("*.PermissionSetExt.al")]
        grants = [s for s in extensions if 'extends "BJF MN Configuration"' in s]
        role = base + "\n".join(grants)
        page = (FRAMEWORK / "src/UI/MNDoctor.Page.al").read_text()
        job = (DIAGNOSTICS / "MNDoctorJob.Codeunit.al").read_text()
        self.assertIn('DoctorRunLog.RunAll(Enum::"BJF Doctor Run Source"::Manual)', page)
        self.assertIn('this.RunDoctor(Enum::"BJF Doctor Run Source"::"Job Queue")', job)
        self.assertIn("DoctorRunLog.RunAll(Source)", job)
        self.assertIn("DiagnosticsRunner.RunAll()", (DIAGNOSTICS / "MNDoctorRunLog.Codeunit.al").read_text())
        runner = (DIAGNOSTICS / "DiagnosticsRunner.Codeunit.al").read_text()
        self.assertIn("DiagnosticCheck.RunCheck(Finding)", runner)
        for entry in ('page "BJF MN Doctor"', 'codeunit "BJF MN Doctor Job"'):
            with self.subTest(entry=entry):
                self.assertIn(entry + " = X", role)
                for name in ("BJF MN Doctor Run Log", "BJF Diagnostics Runner", "BJF MN Provider Assert",
                             "BJF MN Metadata Validator", "BJF MN Provider Catalog", "BJF MN Config Application",
                             "BJF MN Service Lookup", "Example Preflight", "Example MN Provider", "Example Captions"):
                    self.assertIn(f'codeunit "{name}" = X', role, name)
        self.assertIn('tabledata "MobileNAV Master Data" = R', base)
        lookup = (FRAMEWORK / "src/MobileNAV/MNServiceLookup.Codeunit.al").read_text()
        self.assertIn('tabledata "MobileNAV Service Setup" = r', lookup)
        self.assertEqual(len(grants), 1)
        self.assertNotIn("IncludedPermissionSets", grants[0])
        self.assertNotIn("tabledata", grants[0].lower())
        example_role = (EXAMPLE / "permissions/ExampleMNConfig.PermissionSet.al").read_text()
        self.assertIn('tabledata "MobileNAV Service Setup" = r,', example_role)
        self.assertCountEqual(re.findall(r'(\w+) "([^"]+)" = (\w+)', grants[0]), [
            ("codeunit", "Example Preflight", "X"),
            ("codeunit", "Example MN Provider", "X"),
            ("codeunit", "Example Captions", "X"),
        ])

    def test_delegated_lookup_keeps_failure_distinct_from_empty(self):
        source = (PROVIDER / "ExamplePreflight.Codeunit.al").read_text()
        self.assertNotIn('tabledata "MobileNAV Service Setup"', source)
        self.assertNotIn('Record "MobileNAV Service Setup"', source)
        self.assertNotIn("GetLastError", source)
        self.assertNotIn(".GetStatus(", source)
        self.assertEqual(source.count("Application.MobileNAVIsConfigured()"), 1)
        self.assertRegex(source, r"\[TryFunction\]\s+local procedure TryReadServices\(var HasServices: Boolean\)"
                                 r'\s+var\s+Application: Codeunit "BJF MN Config Application";'
                                 r"\s+begin\s+HasServices := Application.MobileNAVIsConfigured\(\);\s+end;")
        guard = "if not this.CheckSetupRead(this.TryReadServices(HasServices), Finding) then"
        before, after = source.split(guard)
        self.assertIn("ProviderAssert.ProviderIsValid", before)
        self.assertTrue(after.lstrip().startswith("exit;"))
        self.assertIn("this.CompanyProblem(HasServices, HasGeneral,", after)

    def test_general_read_requires_services_and_access(self):
        source = (PROVIDER / "ExamplePreflight.Codeunit.al").read_text()
        self.assertRegex(source, r"if HasServices then begin\s+"
                                 r"if not this.CheckSetupRead\(MasterData.ReadPermission\(\), Finding\) then\s+exit;\s+"
                                 r"MasterData.SetLoadFields\([^;]+;\s+HasGeneral := MasterData.Get\(")
        self.assertIn("Could not verify", source)

    def test_setup_blockers_use_distinct_advice_without_fixes(self):
        source = (PROVIDER / "ExamplePreflight.Codeunit.al").read_text()
        self.assertRegex(source, r"Severity := Severity::Blocker;\s+"
                                 r"if not HasServices then\s+exit\(this.ServicesMsg\);\s+"
                                 r"if not HasGeneral then\s+exit\(this.GeneralMsg\);")
        # Doctor's Add overload leaves Fixable false. AddWithFix would offer a repair.
        self.assertNotIn("AddWithFix", source)
        self.assertIn('Finding.Add(Finding."Check Type"::"Example Preflight", Finding.Severity::Blocker, '
                      'StrSubstNo(this.CompanyMsg, CompanyName(), this.ServiceAccessMsg));', source)
        self.assertIn('Finding.Add(Finding."Check Type"::"Example Preflight", Severity, '
                      'StrSubstNo(this.CompanyMsg, CompanyName(), Problem));', source)

    def test_preflight_translations(self):
        units = {}
        for lang in ("g", "de-DE"):
            path = EXAMPLE / f"Translations/MobileNAV Configuration Example.{lang}.xlf"
            units[lang] = {u.attrib["id"]: u for u in ET.parse(path).iterfind(".//{*}trans-unit")}
        source = (PROVIDER / "ExamplePreflight.Codeunit.al").read_text()
        fixture = (ROOT / "MobileNAV Configuration Example Tests/src/ExamplePreflightTest.Codeunit.al").read_text()
        expected = dict(re.findall(r"(\w+)Tok: Label '([^']+)', Locked = true", fixture))
        labels = dict(re.findall(r"(\w+)Msg: Label '([^']+)'", source))
        for name in ("ServiceAccess", "Services", "General"):
            with self.subTest(advice=name):
                self.assertEqual(labels[name], expected[name + "En"])
                note = f"Codeunit Example Preflight - NamedType {name}Msg"
                ids = [key for key, unit in units["g"].items()
                       if unit.findtext('{*}note[@from="Xliff Generator"]') == note]
                self.assertEqual(len(ids), 1)
                self.assertEqual(units["g"][ids[0]].findtext("{*}source"), expected[name + "En"])
                self.assertEqual(units["de-DE"][ids[0]].findtext("{*}target"), expected[name + "De"])
        messages = re.findall(r"Label '([^']+)'", source) + ["Example preflight"]
        for message in messages:
            with self.subTest(message=message):
                ids = [key for key, unit in units["g"].items() if unit.findtext("{*}source") == message]
                self.assertEqual(len(ids), 1)
                translated = units["de-DE"][ids[0]]
                self.assertEqual(translated.findtext("{*}source"), message)
                target = translated.findtext("{*}target")
                self.assertTrue(target)
                self.assertCountEqual(re.findall(r"%[0-9]+", message), re.findall(r"%[0-9]+", target))
