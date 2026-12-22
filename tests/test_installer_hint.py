# SPDX-FileCopyrightText: Project Ro-ASD
# SPDX-License-Identifier: GPL-2.0-or-later
"""The installer's language hint (src/roinstallerhint.h) and the Ro-ASD welcome text."""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
RO = ROOT / "ro/plasma-setup"


def qt_flags():
    if not shutil.which("g++") or not shutil.which("pkg-config"):
        return None
    result = subprocess.run(["pkg-config", "--cflags", "--libs", "Qt6Core"], capture_output=True, text=True)
    return result.stdout.split() if result.returncode == 0 else None


@unittest.skipIf(qt_flags() is None, "needs g++ and Qt6Core development files")
class HintTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.binary = str(Path(cls.tmp.name) / "hint")
        subprocess.run(["g++", "-std=c++20", "-fPIC", "-I", str(RO / "src"), str(ROOT / "tests/installer-hint/main.cpp"),
                        "-o", cls.binary, *qt_flags()], check=True)

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def run_hint(self, *args, stdin=b""):
        return subprocess.run([self.binary, *args], input=stdin, capture_output=True, check=True, timeout=10).stdout

    def parse(self, value):
        raw = value if isinstance(value, bytes) else json.dumps(value).encode()
        return self.run_hint("parse", stdin=raw).decode()

    def test_installer_languages(self):
        for code in ("ar", "de", "en", "es", "fa", "fr", "it", "ja", "pt_BR", "ru", "tr", "zh_CN"):
            with self.subTest(code=code):
                expected = "en_US" if code == "en" else code
                self.assertEqual(self.parse({"schema_version": 1, "installer_ui_language_hint": code}), expected)

    def test_unusable_seeds(self):
        for seed in (b"", b"{", b"[]", b"\x00\xff", {}, {"installer_ui_language_hint": "tr"},
                     {"schema_version": 2, "installer_ui_language_hint": "tr"},
                     {"schema_version": 1}, {"schema_version": 1, "installer_ui_language_hint": 5},
                     {"schema_version": 1, "installer_ui_language_hint": "xx"},
                     {"schema_version": 1, "installer_ui_language_hint": "../../etc"},
                     {"schema_version": 1, "installer_ui_language_hint": "tr\nLC_ALL=C"}):
            with self.subTest(seed=seed):
                self.assertEqual(self.parse(seed), "")

    def test_keyboard_layouts(self):
        layout = lambda code: self.run_hint("layout", code).decode()
        self.assertEqual(layout("tr"), "tr")
        self.assertEqual(layout("pt_BR"), "br")
        self.assertEqual(layout("ja"), "jp")
        # No layout without Latin letters: the user name could not be typed
        for code in ("ar", "fa", "ru", "zh_CN", "en_US", ""):
            self.assertEqual(layout(code), "")

    @unittest.skipUnless(os.geteuid() == 0, "the seed must be owned by root")
    def test_safe_read(self):
        base = Path(self.tmp.name)
        good = base / "seed"
        good.write_bytes(b'{"a":1}')
        self.assertEqual(self.run_hint("read", str(good)), b'{"a":1}')
        link = base / "link"
        link.symlink_to(good)
        fifo = base / "fifo"
        os.mkfifo(fifo)
        big = base / "big"
        big.write_bytes(b" " * 4097)
        foreign = base / "foreign"
        foreign.write_bytes(b"{}")
        os.chown(foreign, 1234, 1234)
        for path in (link, fifo, big, foreign, base, base / "missing"):
            with self.subTest(path=path.name):
                self.assertEqual(self.run_hint("read", str(path)), b"")


class WiringTests(unittest.TestCase):
    def test_language_is_set_before_the_application(self):
        main = (RO / "src/main.cpp").read_text(encoding="utf-8")
        self.assertLess(main.index("RoInstallerHint::language()"), main.index("QApplication app(argc, argv);"))

    def test_language_becomes_the_system_language(self):
        util = (RO / "modules/languageutil/languageutil.cpp").read_text(encoding="utf-8")
        start = util.index("RoInstallerHint::language()")
        self.assertIn("applyLanguage();", util[start:util.index("return;", start)])

    def test_welcome_names_ro_asd(self):
        landing = (RO / "src/qml/LandingComponent.qml").read_text(encoding="utf-8")
        self.assertIn('.replace(/<b>.*<\\/b>/, "<b>Ro-ASD</b>")', landing)
        message = r'msgid "Welcome to<br/><b>Plasma Desktop</b>"\nmsgstr "(.*)"'
        turkish = re.search(message, (RO / "po/tr/org.kde.plasmasetup.po").read_text(encoding="utf-8"))
        self.assertEqual(turkish.group(1), "<b>Ro-ASD</b>’ye<br/>hoş geldiniz")


if __name__ == "__main__":
    unittest.main()
