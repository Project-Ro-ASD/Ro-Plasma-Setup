"""Patch, QML contract, and policy checks for Ro-ASD plasma-setup."""
from collections import Counter
import json
from pathlib import Path
import re
import subprocess
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]

# Ro'nun hesap sayfasına bilerek eklediği metinler (F14 Caps Lock uyarısı); tr çevirisi Ro kataloğunda.
RO_ADDED_I18N = {"account": Counter({"@info:status": 1, "Caps Lock is on": 1})}
CONTROLLER_RE = re.compile(r"\b(?:AccountController|HostnameUtil)\.\w+")
I18N_RE = re.compile(
    r'\bi18n(\w*)\(\s*"((?:[^"\\]|\\.)*)"(?:\s*,\s*"((?:[^"\\]|\\.)*)")?'
)
ALLOWED_SHELL_I18NC = {
    ("@action:button", "Back"),
    ("@action:button", "Next"),
    ("@action:button", "Finish"),
    # Ro: açılış ekranındaki erişilebilirlik menüsü (F18); tr çevirisi Ro kataloğunda
    ("@action:button", "Accessibility"),
    ("@option:check", "Reduce motion"),
    ("@option:check", "Large text"),
    ("@option:check", "Screen reader"),
}
ATTRIBUTION_RE = re.compile(
    r"claude|anthropic|generated with|co-authored-by|gemini|copilot|chatgpt",
    re.IGNORECASE,
)


def _extract_i18n_literals(text: str) -> list[str]:
    literals: list[str] = []
    for match in I18N_RE.finditer(text):
        suffix, first, second = match.groups()
        literals.append(first)
        if suffix.startswith("c") and second is not None:
            literals.append(second)
    return literals


class PatchTests(unittest.TestCase):
    def test_make_patches_check_passes(self):
        proc = subprocess.run(
            [sys.executable, str(ROOT / "tools/make-patches.py"), "--check"],
            cwd=ROOT,
            capture_output=True,
            text=True,
        )
        self.assertEqual(proc.returncode, 0, proc.stdout + proc.stderr)

    def test_ro_qml_files_listed_in_cmake(self):
        ro_qml_dir = ROOT / "ro/plasma-setup/src/qml/ro"
        cmake_text = (ROOT / "ro/plasma-setup/src/CMakeLists.txt").read_text(encoding="utf-8")
        qml_files = sorted(ro_qml_dir.glob("*.qml"))
        self.assertTrue(qml_files, f"No QML files found in {ro_qml_dir}")
        for qml_file in qml_files:
            entry = f"qml/ro/{qml_file.name}"
            self.assertRegex(
                cmake_text,
                rf'(?:^|[\s"\']){re.escape(entry)}(?:$|[\s"\'])',
                f"{entry} is not listed in ro/plasma-setup/src/CMakeLists.txt",
            )

    def test_account_and_hostname_preserve_controllers_and_i18n(self):
        for module in ("account", "hostname"):
            with self.subTest(module=module):
                up_text = (
                    ROOT / "upstream/plasma-setup-6.8.4/modules" / module / "contents/ui/main.qml"
                ).read_text(encoding="utf-8")
                ro_text = (
                    ROOT / "ro/plasma-setup/modules" / module / "contents/ui/main.qml"
                ).read_text(encoding="utf-8")
                self.assertEqual(
                    Counter(CONTROLLER_RE.findall(ro_text)),
                    Counter(CONTROLLER_RE.findall(up_text)),
                )
                self.assertEqual(
                    Counter(_extract_i18n_literals(ro_text)),
                    Counter(_extract_i18n_literals(up_text)) + RO_ADDED_I18N.get(module, Counter()),
                )

    def test_shell_adds_no_user_visible_text(self):
        for name in ("Wizard.qml", "LandingComponent.qml"):
            with self.subTest(shell_file=name):
                up_text = (ROOT / "upstream/plasma-setup-6.8.4/src/qml" / name).read_text(encoding="utf-8")
                ro_text = (ROOT / "ro/plasma-setup/src/qml" / name).read_text(encoding="utf-8")
                self.assertEqual(
                    set(_extract_i18n_literals(ro_text)),
                    set(_extract_i18n_literals(up_text)),
                )

        ro_qml_dir = ROOT / "ro/plasma-setup/src/qml/ro"
        for qml_file in sorted(ro_qml_dir.glob("*.qml")):
            with self.subTest(ro_file=qml_file.name):
                text = qml_file.read_text(encoding="utf-8")
                self.assertIsNone(
                    re.search(r"\bi18n(?!c\b)\w*\s*\(", text),
                    f"Disallowed i18n/i18nd call in {qml_file.name}",
                )
                for call in re.finditer(r"\bi18nc\s*\(", text):
                    parsed = re.match(
                        r'\bi18nc\s*\(\s*"((?:[^"\\]|\\.)*)"\s*,\s*"((?:[^"\\]|\\.)*)"\s*\)',
                        text[call.start():],
                    )
                    self.assertIsNotNone(parsed, f"Unrecognized i18nc call in {qml_file.name}")
                    self.assertIn((parsed.group(1), parsed.group(2)), ALLOWED_SHELL_I18NC)

    def test_contract_declarations_exist_in_qml(self):
        ro_qml_dir = ROOT / "ro/plasma-setup/src/qml/ro"
        contract_lines = (ro_qml_dir / "CONTRACT.md").read_text(encoding="utf-8").splitlines()

        expected: dict[str, list[tuple[str, str]]] = {}
        current_qml: str | None = None
        in_fence = False

        for raw_line in contract_lines:
            heading = re.match(r"^##\s+([A-Za-z0-9_]+\.qml)\s*(?:\(|$)", raw_line)
            if heading:
                current_qml = heading.group(1)
                expected.setdefault(current_qml, [])
                in_fence = False
                continue
            if raw_line.startswith("## "):
                current_qml = None
                in_fence = False
                continue
            if current_qml is None:
                continue
            if raw_line.strip().startswith("```"):
                in_fence = not in_fence
                continue
            if not in_fence:
                continue

            line = re.sub(r"//.*$", "", raw_line).strip()
            if not line:
                continue
            if match := re.match(r"^(?:readonly\s+)?property\s+\S+\s+(\w+)\b", line):
                expected[current_qml].append(("property", match.group(1)))
            elif match := re.match(r"^signal\s+(\w+)\b", line):
                expected[current_qml].append(("signal", match.group(1)))
            elif match := re.match(r"^function\s+(\w+)\b", line):
                expected[current_qml].append(("function", match.group(1)))

        self.assertTrue(expected, "No QML component sections parsed from CONTRACT.md")
        for qml_name, members in expected.items():
            self.assertTrue(members, f"No members listed for {qml_name} in CONTRACT.md")
            qml_text = (ro_qml_dir / qml_name).read_text(encoding="utf-8")
            for kind, name in members:
                with self.subTest(qml=qml_name, kind=kind, name=name):
                    if kind == "property":
                        pattern = (
                            rf"(?m)^\s*(?:(?:readonly|required|default)\s+)*property\s+"
                            rf"(?:alias|[\w.]+(?:\s*<\s*[\w.]+\s*>)?)\s+{re.escape(name)}\b"
                            rf"|^\s*alias\s+{re.escape(name)}\b"
                        )
                    elif kind == "signal":
                        pattern = rf"(?m)^\s*signal\s+{re.escape(name)}\b"
                    else:
                        pattern = rf"(?m)^\s*function\s+{re.escape(name)}\b"
                    self.assertRegex(qml_text, pattern)

    def test_family_page(self):
        mod_dir = ROOT / "modules" / "ro-family"
        meta = json.loads((mod_dir / "metadata.json").read_text(encoding="utf-8"))
        self.assertEqual(meta["KPlugin"]["Id"], "org.ro.plasmasetup.family")
        self.assertEqual(meta["X-KDE-Weight"], 110)
        self.assertEqual(meta["KPlugin"]["Name[tr]"], "Ro ailesi ile tanışın")
        self.assertNotRegex(json.dumps(meta, ensure_ascii=False), r"\bRO\b")

        qml_text = (mod_dir / "contents/ui/main.qml").read_text(encoding="utf-8")
        # Informational only: no process, no settings, no D-Bus calls
        self.assertIsNone(re.search(r"Qt\.openUrlExternally|Process|KConfig|DBus|onClicked", qml_text))
        # Every application card has an icon, and the page shows the eight agreed applications
        icons = re.findall(r'\{\s*icon:\s*"([^"]+)"', qml_text)
        self.assertEqual(icons, ["ro-store", "io.github.projectroasd.rocontrol", "ro-assist", "ro-gallery",
                                 "org.roasd.RoMusic", "org.ro_asd.ro_screenshot", "org.kde.dolphin",
                                 "preferences-system"])

        # Every string the page shows is in the Ro catalog and translated to Turkish
        strings = re.findall(r'i18ndc?\("org\.ro\.plasmasetup",\s*(?:"([^"]+)",\s*)?\s*"([^"]+)"', qml_text)
        po = (ROOT / "po/tr.po").read_text(encoding="utf-8")
        pot = (ROOT / "po/org.ro.plasmasetup.pot").read_text(encoding="utf-8")
        flat = lambda text: re.sub(r'"\n"', "", text)
        for context, msgid in strings:
            with self.subTest(msgid=msgid):
                head = (f'msgctxt "{context}"\n' if context else "") + f'msgid "{msgid}"\n'
                self.assertIn(head, flat(pot))
                self.assertRegex(flat(po), re.escape(head) + r'msgstr "[^"]+"')

    def test_system_page_removed(self):
        # The "Choose your system" page (weight 120) was dropped; it must not come back by accident
        self.assertFalse((ROOT / "modules/ro-system").exists())
        spec = (ROOT / "packaging/fedora/plasma-setup.spec").read_text(encoding="utf-8")
        self.assertNotIn("ro-system", spec)

    def test_preferences_page(self):
        mod_dir = ROOT / "modules" / "ro-preferences"
        meta = json.loads((mod_dir / "metadata.json").read_text(encoding="utf-8"))
        self.assertEqual(meta["KPlugin"]["Id"], "org.ro.plasmasetup.preferences")
        self.assertEqual(meta["X-KDE-Weight"], 130)

        qml_text = (mod_dir / "contents/ui/main.qml").read_text(encoding="utf-8")
        self.assertIn("import org.kde.plasmasetup.roappsutil as Apps", qml_text)
        # The page records choices only; installing and removing are the first-boot service's job
        self.assertIsNone(re.search(r"Process|pkexec|dnf|flatpak install|Qt\.openUrlExternally", qml_text))
        self.assertRegex(qml_text, r"available:\s*Apps\.RoAppsUtil\.available")

        # The page's categories are the catalog's, in the same order
        page_ids = re.findall(r'\{\s*id:\s*"([a-z]+)",\s*\n\s*title:', qml_text)
        catalog = json.loads((ROOT / "tests/fixtures/firstboot-catalog/catalog-v1.json").read_text(encoding="utf-8"))
        self.assertEqual(page_ids, [c["id"] for c in catalog["categories"]])

        strings = re.findall(r'i18nd[cp]?\("org\.ro\.plasmasetup",\s*(?:"([^"]+)",\s*)?\s*"([^"]+)"', qml_text)
        self.assertGreater(len(strings), 15)
        po = (ROOT / "po/tr.po").read_text(encoding="utf-8")
        flat = lambda text: re.sub(r'"\n"', "", text)
        for first, second in strings:
            # i18ndc: (context, text); i18nd: (text); i18ndp: (singular, plural) - the singular is the msgid
            context, msgid = (first, second) if first and not first.startswith("%") else ("", first or second)
            with self.subTest(msgid=msgid):
                head = (f'msgctxt "{context}"\n' if context else "") + f'msgid "{msgid}"\n'
                self.assertRegex(flat(po), re.escape(head) + r'(msgid_plural "[^"]+"\n)?msgstr(\[0\])? "[^"]+"')

    def test_firstboot_catalog_fixture(self):
        catalog = json.loads((ROOT / "tests/fixtures/firstboot-catalog/catalog-v1.json").read_text(encoding="utf-8"))
        self.assertEqual(catalog["version"], 1)
        plain = re.compile(r"^[a-z0-9][a-z0-9._-]{0,63}$")
        seen = set()
        for category in catalog["categories"]:
            with self.subTest(category=category["id"]):
                self.assertRegex(category["id"], plain)
                apps = category["apps"]
                self.assertLessEqual(len(apps), 3, "at most three choices per category")
                preinstalled = [a["id"] for a in apps if a.get("preinstalled")]
                self.assertLessEqual(len(preinstalled), 1)
                # Only a category with a default application may replace a preinstalled one
                if preinstalled:
                    self.assertTrue(category.get("defaultHandler"))
                for app in apps:
                    self.assertRegex(app["id"], plain)
                    self.assertNotIn(app["id"], seen)
                    seen.add(app["id"])
                    self.assertTrue(app.get("rpm") or app.get("flatpak"), app["id"])
                    if "/" in app["icon"]:
                        self.assertTrue((ROOT / "tests/fixtures/firstboot-catalog" / app["icon"]).is_file())

    def test_firstboot_directory_is_writable_by_the_wizard(self):
        conf = (ROOT / "packaging/fedora/plasma-setup-ro-firstboot.conf").read_text(encoding="utf-8")
        self.assertRegex(conf, r"(?m)^d /var/lib/ro-asd/firstboot/apps 0755 plasma-setup plasma-setup -$")
        # The installer keeps the parents 0700: the wizard may only pass through them
        self.assertRegex(conf, r"(?m)^a\+ /var/lib/ro-asd - - - - user:plasma-setup:--x$")
        self.assertRegex(conf, r"(?m)^a\+ /var/lib/ro-asd/firstboot - - - - user:plasma-setup:--x$")
        util = (ROOT / "ro/plasma-setup/modules/roappsutil/roappsutil.cpp").read_text(encoding="utf-8")
        self.assertIn("/var/lib/ro-asd/firstboot/apps/selection-v1.json", util)
        self.assertIn("/usr/share/ro-store/firstboot/catalog-v1.json", util)

    def test_ready_page_is_final(self):
        mod_dir = ROOT / "modules" / "ro-ready"
        meta = json.loads((mod_dir / "metadata.json").read_text(encoding="utf-8"))
        self.assertEqual(meta["X-KDE-Weight"], 140)
        qml_text = (mod_dir / "contents/ui/main.qml").read_text(encoding="utf-8")
        # Read-only summary: no settings, processes or writes
        self.assertIsNone(re.search(r"setSelected|cycleDefault|Process|KConfig|\.finish\(", qml_text))
        self.assertIn('objectName: "ro-ready-apps"', qml_text)
        # Upstream's finished page is hidden, so this page carries Finish
        finished = (ROOT / "ro/plasma-setup/modules/finished/contents/ui/main.qml").read_text(encoding="utf-8")
        self.assertRegex(finished, r"(?m)^\s*available:\s*false\b")

    def test_all_ro_page_strings_translated(self):
        po = re.sub(r'"\n"', "", (ROOT / "po/tr.po").read_text(encoding="utf-8"))
        pot = re.sub(r'"\n"', "", (ROOT / "po/org.ro.plasmasetup.pot").read_text(encoding="utf-8"))
        pattern = re.compile(r'i18nd([cp]?)\("org\.ro\.plasmasetup",\s*"([^"]+)"(?:,\s*"([^"]+)")?')
        for qml in sorted((ROOT / "modules").glob("*/contents/ui/main.qml")):
            for kind, first, second in pattern.findall(qml.read_text(encoding="utf-8")):
                context, msgid = (first, second) if kind == "c" else ("", first)
                with self.subTest(page=qml.parts[-4], msgid=msgid):
                    head = (f'msgctxt "{context}"\n' if context else "") + f'msgid "{msgid}"\n'
                    self.assertIn(head, pot)
                    self.assertRegex(po, re.escape(head) + r'(msgid_plural "[^"]+"\n)?msgstr(\[0\])? "[^"]+"')

    def test_login_screen_user_action(self):
        # #12: Finish preselects the new account on the login screen
        ro = ROOT / "ro/plasma-setup"
        action = "org.kde.plasmasetup.setloginscreenuser"
        self.assertIn(f"[{action}]", (ro / "src/auth/org.kde.plasmasetup.actions").read_text(encoding="utf-8"))
        self.assertIn(f'"{action}"', (ro / "files/plasma-setup-polkit.rules").read_text(encoding="utf-8"))
        helper = (ro / "src/auth/authhelper.cpp").read_text(encoding="utf-8")
        body = helper[helper.index("PlasmaSetupAuthHelper::setloginscreenuser"):helper.index("UserInfo PlasmaSetupAuthHelper::getUserInfo")]
        # Writes as the plasmalogin user, never as root, and only for an existing regular user
        self.assertIn("PrivilegeGuard guard(greeterInfo);", body)
        self.assertIn("getUserInfo(", body)
        # The login screen language is not touched: it follows localed (#20 not reproducible)
        self.assertNotIn("plasma-localerc", helper)
        util = (ro / "src/initialstartutil.cpp").read_text(encoding="utf-8")
        finish = util[util.index("void InitialStartUtil::finish()"):]
        self.assertLess(finish.index("doUserCreationSteps();"), finish.index("setLoginScreenUser();"))
        self.assertLess(finish.index("setLoginScreenUser();"), finish.index("createCompletionFlag();"))

    def test_pages_use_the_free_screen_space(self):
        # Beta report: pages were cut in a fixed 40 % x 50 % box with the scroll bar switched off
        ro = ROOT / "ro/plasma-setup"
        wizard = (ro / "src/qml/Wizard.qml").read_text(encoding="utf-8")
        self.assertNotRegex(wizard, r"Layout\.preferredHeight:\s*root\.height \* 0\.5")
        self.assertIn("policy: pageScroll.scrollable ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff", wizard)
        self.assertIn("item.contentItem?.implicitHeight", wizard)
        for page in ("ro-family", "ro-preferences", "ro-ready"):
            with self.subTest(page=page):
                qml = (ROOT / "modules" / page / "contents/ui/main.qml").read_text(encoding="utf-8")
                self.assertIn("readonly property bool roWidePage: true", qml)
                # Centring by anchor pushes the top of a tall page out of reach
                self.assertNotIn("anchors.verticalCenterOffset", qml)
        # A list must not set the page height, nor may a page size itself from its own height
        for page in ("language", "keyboard", "wifi"):
            with self.subTest(page=page):
                qml = (ro / "modules" / page / "contents/ui/main.qml").read_text(encoding="utf-8")
                self.assertIn("Layout.preferredHeight: Kirigami.Units.gridUnit * 14", qml)
                self.assertNotRegex(qml, r"implicitHeight:\s*mainColumn\.height")

    def test_no_fedora_look_and_feel(self):
        spec = (ROOT / "packaging/fedora/plasma-setup.spec").read_text(encoding="utf-8")
        self.assertNotRegex(spec, r"(?m)^(Requires|Recommends):\s*plasma-lookandfeel-fedora")
        self.assertRegex(spec, r"(?m)^Requires:\s*ro-theme")
        util = (ROOT / "ro/plasma-setup/modules/prepareutil/prepareutil.cpp").read_text(encoding="utf-8")
        self.assertNotIn("org.fedoraproject", util)

    def test_no_ai_attribution_in_tracked_files(self):
        proc = subprocess.run(
            ["git", "ls-files", "-z", "--", "ro", "modules", "patches", "packaging", "style"],
            cwd=ROOT,
            capture_output=True,
            check=True,
        )
        tracked = [p for p in proc.stdout.decode("utf-8", errors="replace").split("\0") if p]
        for rel in tracked:
            path = ROOT / rel
            if not path.is_file():
                continue
            raw = path.read_bytes()
            if b"\x00" in raw:
                continue
            text = raw.decode("utf-8", errors="replace")
            match = ATTRIBUTION_RE.search(text)
            self.assertIsNone(
                match,
                f"Disallowed attribution {match.group(0)!r} in {rel}" if match else "",
            )
