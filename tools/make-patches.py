#!/usr/bin/env python3
# SPDX-FileCopyrightText: Project Ro-ASD
# SPDX-License-Identifier: GPL-2.0-or-later
"""Regenerate patches/plasma-setup/*.patch from upstream/plasma-setup-<ver>/ and ro/plasma-setup/.

upstream/ holds unmodified upstream files, ro/ holds the Ro versions (same relative paths)
plus new Ro files. Each patch is the diff of one group of paths. Run after editing ro/.
  tools/make-patches.py           write the patches
  tools/make-patches.py --check   fail if a patch is out of date
"""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VERSION = "6.8.4"
UPSTREAM = ROOT / f"upstream/plasma-setup-{VERSION}"
RO = ROOT / "ro/plasma-setup"
OUT = ROOT / "patches/plasma-setup"

# patch name -> paths (files, or directories whose *.qml files are all new)
GROUPS = {
    "0001-ro-wizard-shell": ["src/CMakeLists.txt", "src/qml/Wizard.qml", "src/qml/ro"],
    "0002-ro-landing-backdrop": ["src/qml/LandingComponent.qml", "src/qml/SessionMenu.qml"],
    "0003-ro-controls-style": ["src/main.cpp", "src/roaccessibility.h", "src/roaccessibility.cpp"],
    "0004-ro-account-hostname-layout": ["modules/account/contents/ui/main.qml",
                                        "modules/hostname/contents/ui/main.qml"],
    "0005-ro-finished-page": ["modules/finished/contents/ui/main.qml"],
    "0006-ro-translucent-lists": ["modules/language/contents/ui/main.qml",
                                  "modules/keyboard/contents/ui/main.qml",
                                  "modules/wifi/contents/ui/main.qml"],
    "0007-ro-time-page": ["modules/time/contents/ui/main.qml",
                          "modules/timeutil/CMakeLists.txt",
                          "modules/timeutil/timeutil.cpp",
                          "modules/timeutil/timeutil.h"],
    "0008-ro-prepare-page": ["modules/prepare/contents/ui/main.qml",
                             "modules/prepareutil/prepareutil.cpp",
                             "modules/prepareutil/prepareutil.h"],
    "0009-ro-turkish-catalog": ["po/tr/org.kde.plasmasetup.po",
                                  "po/tr/plasma-setup-time.po",
                                  "po/es/org.kde.plasmasetup.po"],
    "0010-ro-apps-util": ["modules/CMakeLists.txt",
                          "modules/roappsutil/CMakeLists.txt",
                          "modules/roappsutil/roappsutil.cpp",
                          "modules/roappsutil/roappsutil.h"],
    "0011-ro-login-screen-user": ["files/plasma-setup-polkit.rules",
                                      "src/auth/authhelper.cpp",
                                      "src/auth/authhelper.h",
                                      "src/auth/org.kde.plasmasetup.actions",
                                      "src/initialstartutil.cpp",
                                      "src/initialstartutil.h"],
    "0012-ro-installer-language": ["src/roinstallerhint.h",
                                   "src/keyboardutil.cpp",
                                   "src/keyboardutil.h",
                                   "modules/languageutil/languageutil.cpp"],
}


def files(rel):
    path = RO / rel
    if path.is_dir():
        return sorted(str(p.relative_to(RO)) for p in path.glob("*.qml"))
    return [rel]


def diff(rel):
    old, new = UPSTREAM / rel, RO / rel
    a = str(old) if old.exists() else "/dev/null"
    r = subprocess.run(["diff", "-u", "--label", f"a/{rel}" if old.exists() else "/dev/null",
                        "--label", f"b/{rel}", a, str(new)], capture_output=True, text=True)
    if r.returncode > 1:
        sys.exit(r.stderr)
    return (f"diff -u a/{rel} b/{rel}\n" + r.stdout) if r.stdout else ""


def main():
    check = "--check" in sys.argv
    OUT.mkdir(parents=True, exist_ok=True)
    stale = []
    for name, rels in GROUPS.items():
        text = "".join(diff(f) for rel in rels for f in files(rel))
        target = OUT / f"{name}.patch"
        if check:
            if not text and not target.exists():
                continue
            if not target.exists() or target.read_text() != text:
                stale.append(target.name)
        elif text:
            target.write_text(text)
        elif target.exists():
            target.unlink()
    if stale:
        sys.exit("out of date (run tools/make-patches.py): " + ", ".join(stale))


if __name__ == "__main__":
    main()
