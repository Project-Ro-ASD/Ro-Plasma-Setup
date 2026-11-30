#!/usr/bin/env python3
"""Pinned, unprivileged Plasma Setup development tests. No wizard execution."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys
import tarfile
import tempfile
import urllib.request
import zlib

ROOT = Path(__file__).resolve().parents[1]
LOCK = json.loads((ROOT / "tests/baseline.json").read_text())
# Upstream version comes only from the pinned NEVRA, e.g. plasma-setup-6.8.2-1.fc44.x86_64.
VERSION = LOCK["nevra"].split("-")[2]
SAMPLE = ROOT / "tests/development-package"
SAMPLE_ID = "org.ro.plasmasetup.development"
LANGUAGE = "org.kde.plasmasetup.language"
FINISHED = "org.kde.plasmasetup.finished"

# Ro pages shipped from modules/<name>/ (installed as org.ro.plasmasetup.<name>).
MODULES = ROOT / "modules"
PO_DIR = ROOT / "po"
THEME_FIXTURE = ROOT / "tests/fixtures/ro-theme"
RO_DOMAIN = "org.ro.plasmasetup"
THEME_IMPORT = "file:///usr/share/ro-theme/qml/org/ro/theme"
THEME_LOGO = "file:///usr/share/ro-theme/brand/roasd-logo.png"
RO_PAGES = {
    "welcome": {"id": "org.ro.plasmasetup.welcome", "weight": 1},
    # PR-03 skeleton pages: frame only, content provided separately
    "ro-family": {"id": "org.ro.plasmasetup.family", "weight": 110},
    "ro-system": {"id": "org.ro.plasmasetup.system", "weight": 120},
    "ro-preferences": {"id": "org.ro.plasmasetup.preferences", "weight": 130},
    "ro-ready": {"id": "org.ro.plasmasetup.ready", "weight": 140},
}
RO_WEIGHTS = (1, 110, 120, 130, 140, 190)
# English source text of each labelled item; checked against the page QML by the unit tests.
PAGE_TEXT = {
    "welcome": {
        "title": "Welcome to Ro-ASD",
        "body": "A few short steps will set up your computer: keyboard, account, time and network.",
        "hint": "You can change every choice later in System Settings.",
    },
    # Skeleton pages carry no text of their own
    "ro-family": {}, "ro-system": {}, "ro-preferences": {}, "ro-ready": {},
}
# Card widths for the layout checks: narrow and the wizard's maximum (30 grid units of 18 px).
CARD_WIDTHS = (320, 540)


class ContractError(RuntimeError):
    pass


def require(condition, message):
    if not condition:
        raise ContractError(message)


def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def verify_baseline():
    provenance = LOCK["provenance"]
    path = ROOT / provenance["baseline_path"]
    require(sha(path) == provenance["baseline_sha256"], "PR-01 baseline changed; review and repin before testing")
    baseline = json.loads(path.read_text())
    require(LOCK["artifacts"] == baseline["artifacts"] and LOCK["srpm_contents"] == baseline["srpm_contents"]
            and LOCK["installed_modules"] == baseline["fedora"]["installed_modules"], "harness lock differs from PR-01 baseline")


def command(args, **kwargs):
    result = subprocess.run(args, check=True, capture_output=True, text=True, **kwargs)
    return result.stdout.strip()


def metadata(path, installed_name=None):
    """Validate a package; installed_name is the directory name it will have once installed."""
    path = Path(path)
    data = json.loads((path / "metadata.json").read_text())
    plugin = data.get("KPlugin", {})
    require(data.get("KPackageStructure") == "KDE/PlasmaSetup", f"{path}: wrong KPackageStructure")
    require(data.get("X-KDE-ParentApp") == "org.kde.plasmasetup", f"{path}: wrong parent app")
    require(isinstance(plugin.get("Id"), str) and plugin["Id"], f"{path}: missing plugin ID")
    require((installed_name or path.name) == plugin["Id"] or path == SAMPLE, f"{path}: directory/ID mismatch")
    for field in ("Name", "Description", "License"):
        require(isinstance(plugin.get(field), str) and plugin[field], f"{path}: missing KPlugin.{field}")
    require((path / "contents/ui/main.qml").is_file(), f"{path}: missing required mainscript")
    return {"id": plugin["Id"], "weight": data.get("X-KDE-Weight")}


def ro_page_names():
    """Names of the Ro page directories present; any directory that is not registered fails."""
    names = sorted(p.name for p in MODULES.iterdir() if p.is_dir()) if MODULES.is_dir() else []
    for name in names:
        require(name in RO_PAGES, f"modules/{name}: unregistered Ro page; add it to RO_PAGES with its reserved weight")
    return names


def ro_page_metadata(name):
    page = metadata(MODULES / name, installed_name=RO_PAGES[name]["id"])
    require(page == RO_PAGES[name], f"modules/{name}: expected {RO_PAGES[name]}, found {page}")
    return page


def validate_order(pages):
    """Stricter Ro policy: Qt's toInt/sort do not reject malformed weights or ties."""
    ids, weights = set(), set()
    for page in pages:
        ident, weight = page["id"], page.get("weight")
        require(ident not in ids, f"duplicate plugin ID: {ident}")
        require(type(weight) is int and 0 <= weight <= 200, f"{ident}: weight must be an integer in [0, 200]")
        require(weight not in weights, f"duplicate weight {weight}: {ident}")
        if ident.startswith("org.ro."):
            require(weight in RO_WEIGHTS, f"{ident}: reserved Ro weights are {RO_WEIGHTS}")
        ids.add(ident)
        weights.add(weight)
    ordered = sorted(pages, key=lambda page: page["weight"])
    require(ordered and ordered[0] == {"id": LANGUAGE, "weight": 0}, "language must remain first at weight 0")
    require(ordered[-1] == {"id": FINISHED, "weight": 200}, "upstream finished must remain last at weight 200")
    return ordered


def contracts():
    base = [{"id": p["id"], "weight": p["weight"]} for p in LOCK["installed_modules"]]
    sample = metadata(SAMPLE)
    require(sample == {"id": SAMPLE_ID, "weight": 1}, "development sample must have its unique ID and weight 1")
    qml = (SAMPLE / "contents/ui/main.qml").read_text()
    for item in ("import QtQuick", "import QtQuick.Controls", "import QtQuick.Layouts",
                 "import org.kde.plasmasetup.components", "PlasmaSetupComponents.SetupModule",
                 "available:", "nextEnabled:", "contentItem:"):
        require(item in qml, f"sample missing public import/property: {item}")
    # Real Ro pages take their reserved slots; the development sample and a
    # placeholder stand in for any slot whose page is not implemented yet.
    real = [ro_page_metadata(name) for name in ro_page_names()]
    taken = {page["weight"] for page in real}
    pages = base + real
    if 1 not in taken:
        pages.append(sample)
    if 190 not in taken:
        pages.append({"id": "org.ro.plasmasetup.future-overview-fixture", "weight": 190})
    return validate_order(pages)


def prepare(cache):
    cache.mkdir(parents=True, exist_ok=True)
    for artifact in LOCK["artifacts"]:
        path = cache / artifact["filename"]
        if not path.exists():
            temporary = path.with_suffix(path.suffix + ".download")
            with urllib.request.urlopen(artifact["url"], timeout=90) as response, temporary.open("wb") as output:
                shutil.copyfileobj(response, output)
            temporary.rename(path)
        require(sha(path) == artifact["sha256"], f"SHA256 mismatch: {path}; remove corrupt cache and retry")
    srpm = cache / "srpm"
    if not srpm.exists():
        srpm.mkdir()
        payload = subprocess.check_output(["rpm2cpio", str(cache / LOCK["artifacts"][0]["filename"])])
        subprocess.run(["cpio", "-idm", "--quiet", "--no-absolute-filenames"], input=payload, cwd=srpm, check=True)
    for entry in LOCK["srpm_contents"]:
        require(sha(srpm / entry["path"]) == entry["sha256"], f"SRPM payload drift: {entry['path']}")
    source = cache / "source"
    if not source.exists():
        source.mkdir()
        with tarfile.open(srpm / f"plasma-setup-{VERSION}.tar.xz") as archive:
            archive.extractall(source, filter="data")
    tree = source / f"plasma-setup-{VERSION}"
    for patch in srpm.glob("*.patch"):
        require("src/components/" not in patch.read_text(), f"Fedora now patches SetupModule: review {patch.name}")
    verify_source(tree)
    return tree


def verify_source(tree):
    for name, digest in LOCK["source_files"].items():
        require(sha(tree / name) == digest, f"pinned upstream source drift: {name}")


def installed():
    release = dict(line.split("=", 1) for line in Path("/etc/os-release").read_text().splitlines() if "=" in line)
    require(release.get("ID", "").strip('"') == "fedora" and release.get("VERSION_ID", "").strip('"') == "44", "package checks require Fedora 44")
    actual = command(["rpm", "-q", "--qf", "%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}", "plasma-setup"])
    require(actual == LOCK["nevra"], f"unsupported baseline: {actual}; expected {LOCK['nevra']}")
    owned = set(command(["rpm", "-ql", "plasma-setup"]).splitlines())
    for name, digest in LOCK["runtime_files"].items():
        path = Path("/") / name
        require(str(path) in owned and sha(path) == digest, f"Fedora runtime payload drift: {path}")
    root = Path("/usr/share/plasma/packages")
    pages = []
    for page in LOCK["installed_modules"]:
        path = root / page["id"]
        require(str(path / "metadata.json") in owned, f"not Fedora-owned: {path}")
        actual_page = metadata(path)
        require(actual_page == {"id": page["id"], "weight": page["weight"]}, f"installed metadata drift: {path}")
        require(sha(path / "contents/ui/main.qml") == page["main_qml_sha256"], f"installed QML drift: {path}")
        pages.append(actual_page)
    plugin = "/usr/lib64/qt6/plugins/kf6/packagestructure/plasmasetup.so"
    # Query the payload rather than assuming the plugin directory used by other KDE releases.
    candidates = [p for p in owned if p.endswith("/packagestructure/plasmasetup.so")]
    require(len(candidates) == 1 and Path(candidates[0]).is_file(), f"missing real Fedora KPackage structure plugin: {plugin}")
    components = "/usr/lib64/qt6/qml/org/kde/plasmasetup/components/"
    require(components + "qmldir" in owned, "missing upstream QML module descriptor")
    require(not any(p.startswith(components) and p.endswith(".so") for p in owned), "component packaging changed: revisit static plugin harness")
    validate_order(pages)
    return {"nevra": actual, "package_structure_plugin": candidates[0], "qml_components": "static plugin embedded in upstream executable", "pages": pages}


def snapshot(path):
    return {str(p.relative_to(path)): sha(p) for p in sorted(path.rglob("*")) if p.is_file()}


def stage(sandbox, weight):
    """Install only in a harness-created fresh XDG_DATA_HOME, never system/home paths."""
    require((sandbox / ".ro-harness-sandbox").is_file(), "refusing installation outside harness sandbox")
    destination = sandbox / "data/plasma/packages" / SAMPLE_ID
    require(not destination.exists() and not destination.is_symlink(), "sample destination already exists; refusing replacement")
    shutil.copytree(SAMPLE, destination)
    data = json.loads((destination / "metadata.json").read_text())
    data["X-KDE-Weight"] = weight
    (destination / "metadata.json").write_text(json.dumps(data, indent=2) + "\n")
    return destination


# ---- Ro page support: translations, staging and result checks ----

def unescape_po(text):
    escapes = {"n": "\n", "t": "\t", '"': '"', "\\": "\\"}
    return re.sub(r"\\(.)", lambda m: escapes.get(m.group(1), m.group(0)), text)


def parse_po(path):
    """Minimal gettext catalog reader: returns header fields, entries and fuzzy ids."""
    entries, fuzzy, order = {}, [], []
    current, field, flags = {}, None, set()

    def finish():
        nonlocal current, field, flags
        if "msgid" in current:
            require("msgctxt" not in current, f"{path}: msgctxt is not used by the Ro pages")
            require("msgid_plural" not in current, f"{path}: plural forms are not used by the Ro pages")
            key = current["msgid"]
            require(key not in entries, f"{path}: duplicate msgid {key!r}")
            entries[key] = current.get("msgstr", "")
            order.append(key)
            if "fuzzy" in flags:
                fuzzy.append(key)
        current, field, flags = {}, None, set()

    for number, line in enumerate(Path(path).read_text(encoding="utf-8").splitlines(), 1):
        line = line.strip()
        if not line:
            finish()
        elif line.startswith("#,"):
            flags.update(flag.strip() for flag in line[2:].split(","))
        elif line.startswith("#"):
            continue
        elif line.startswith('"'):
            require(field is not None and line.endswith('"') and len(line) >= 2, f"{path}:{number}: bad continuation")
            current[field] += unescape_po(line[1:-1])
        else:
            match = re.fullmatch(r'(msgctxt|msgid_plural|msgid|msgstr(?:\[\d+\])?)\s+"(.*)"', line)
            require(match, f"{path}:{number}: unsupported line {line!r}")
            field = match.group(1)
            if field == "msgid" and "msgid" in current:
                finish()
            current[field] = unescape_po(match.group(2))
    finish()
    require("" in entries, f"{path}: missing header")
    header = dict(line.split(": ", 1) for line in entries.pop("").splitlines() if ": " in line)
    order.remove("")
    return {"header": header, "entries": entries, "order": order, "fuzzy": [k for k in fuzzy if k]}


I18N_CALL = re.compile(r"\bi18n\w*\s*\(")
I18ND_LITERAL = re.compile(r'\bi18nd\(\s*"((?:[^"\\]|\\.)*)"\s*,\s*"((?:[^"\\]|\\.)*)"\s*\)')


def qml_strings(text):
    """(domain, msgid) of every translated string. Any other translation call is rejected."""
    found = [(unescape_po(m.group(1)), unescape_po(m.group(2))) for m in I18ND_LITERAL.finditer(text)]
    require(len(I18N_CALL.findall(text)) == len(found) and "qsTr" not in text,
            "page QML must translate only through i18nd(\"domain\", \"literal\")")
    return found


def stage_theme(sandbox, logo=True):
    """Test-only substitution of the system Ro-Theme module: the pinned fixture, in the sandbox."""
    require((sandbox / ".ro-harness-sandbox").is_file(), "refusing theme staging outside harness sandbox")
    fixture = json.loads((THEME_FIXTURE / "PROVENANCE.json").read_text())
    for name, digest in fixture["files"].items():
        require(sha(THEME_FIXTURE / name) == digest, f"theme fixture drift: {name}")
    theme = sandbox / "theme"
    shutil.copytree(THEME_FIXTURE / "qml", theme / "qml")
    module = theme / "qml/org/ro/theme"
    if logo:
        # Stand-in image: the canonical logo is not copied; only its availability matters.
        raw = b"".join(b"\x00" + bytes((0x21, 0x39, 0x66, 0xFF)) * 16 for _ in range(16))
        def chunk(kind, body):
            return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
        png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 16, 16, 8, 6, 0, 0, 0)) \
            + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
        (theme / "brand").mkdir()
        (theme / "brand/roasd-logo.png").write_bytes(png)
        brand = (module / "RoBrand.qml").read_text()
        require(brand.count(THEME_LOGO) == 1, "RoBrand logo URL changed; review the fixture")
        (module / "RoBrand.qml").write_text(brand.replace(THEME_LOGO, (theme / "brand/roasd-logo.png").as_uri()))
    return module.as_uri()


def stage_page(sandbox, name, theme_uri):
    """Copy one Ro page into the sandbox's XDG_DATA_HOME, importing the fixture theme module."""
    require((sandbox / ".ro-harness-sandbox").is_file(), "refusing installation outside harness sandbox")
    destination = sandbox / "data/plasma/packages" / RO_PAGES[name]["id"]
    require(not destination.exists() and not destination.is_symlink(), "page destination already exists; refusing replacement")
    shutil.copytree(MODULES / name, destination)
    main = destination / "contents/ui/main.qml"
    original = main.read_text()
    require(original.count(f'import "{THEME_IMPORT}" as RoTheme') == 1, f"{name}: unexpected Ro-Theme import")
    main.write_text(original.replace(THEME_IMPORT, theme_uri))
    return destination


def build_catalog(sandbox):
    """Compile po/tr.po into a sandbox locale tree laid out like /usr/share/locale."""
    require(shutil.which("msgfmt") is not None, "msgfmt (gettext) is required to build the test catalog")
    target = sandbox / "locale-root/locale/tr/LC_MESSAGES"
    target.mkdir(parents=True)
    command(["msgfmt", "--check", "--check-format", "-o", str(target / f"{RO_DOMAIN}.mo"), str(PO_DIR / "tr.po")])
    return sandbox / "locale-root"


def expected_texts(name, translated):
    english = PAGE_TEXT[name]
    if not translated:
        return dict(english)
    entries = parse_po(PO_DIR / "tr.po")["entries"]
    return {key: entries[value] for key, value in english.items()}


def check_geometry(layout, name):
    """Width/overflow rules for one measured layout (pure function; see the unit tests)."""
    content, panel, tolerance = layout["content"], layout["panel"], 0.5
    require(content["width"] > 0 and content["height"] > 0, f"{name}: content has no size")
    inside = lambda r: (r["x"] >= -tolerance and r["y"] >= -tolerance
                        and r["x"] + r["width"] <= content["width"] + tolerance
                        and r["y"] + r["height"] <= content["height"] + tolerance)
    require(panel["width"] > 0 and inside(panel), f"{name}: panel leaves the content area at {layout['card_width']}")
    require(layout["column"]["height"] >= layout["column"]["implicit_height"] - tolerance, f"{name}: column squeezed")
    for label, rect in layout["labels"].items():
        where = f"{name}.{label} at {layout['card_width']}"
        require(rect["width"] > 0, f"{where}: no width")
        require(rect["content_width"] <= rect["width"] + tolerance, f"{where}: text overflows its label")
        require(rect["content_height"] <= rect["height"] + tolerance, f"{where}: text taller than its label")
        require(not rect["truncated"] and rect["line_count"] >= 1, f"{where}: truncated")
        require(inside(rect), f"{where}: overflows the content width")
    logo = layout.get("logo")
    if logo and logo["visible"]:
        require(logo["width"] > 0 and inside(logo), f"{name}: logo outside the content area")


def check_symmetry(layout, name):
    """Mirroring keeps the centered panel centered."""
    panel, width = layout["panel"], layout["content"]["width"]
    require(abs(panel["x"] - (width - panel["x"] - panel["width"])) <= 1.0, f"{name}: panel not centered")


def check_page_result(name, result, translated, allow_logo_error=False):
    page = RO_PAGES[name]
    require(result.get("status") == "passed", f"{name}: probe did not pass")
    require(not result.get("messages"), f"{name}: QML/Qt warnings: {result.get('messages')}")
    require(len(result["instances"]) == 2 and result["instances"][0] == result["instances"][1],
            f"{name}: second construction differs from the first")
    state = result["instances"][1]
    require(state["available"] is True and state["nextEnabled"] is True, f"{name}: available/nextEnabled must be true")
    require(state["content_object_name"] == f"ro-{name}-content", f"{name}: wrong contentItem")
    expected = expected_texts(name, translated)
    actual = {key: state.get(key) for key in expected}
    require(actual == expected, f"{name}: texts {actual} != {expected}")
    require(len(result["layouts"]) == len(CARD_WIDTHS) and [l["card_width"] for l in result["layouts"]] == list(CARD_WIDTHS),
            f"{name}: layouts were not measured at {CARD_WIDTHS}")
    for layout in result["layouts"]:
        check_geometry(layout, name)
        check_symmetry(layout, name)
        require(layout["sentinel_effective_alignment"] == 1 and not layout["render"]["frame_null"], f"{name}: LTR setup invalid")
        logo = layout.get("logo")
        if logo:
            require(logo["status"] == (3 if allow_logo_error else 1) and logo["visible"] is (not allow_logo_error),
                    f"{name}: logo state {logo}")
    rtl = result["rtl"]
    check_geometry(rtl, name)
    check_symmetry(rtl, name)
    require(rtl["rtl"] is True and rtl["sentinel_effective_alignment"] == 2, f"{name}: RTL host did not mirror")
    require(rtl["labels"].keys() == result["layouts"][-1]["labels"].keys(), f"{name}: RTL changed the label set")
    for label, rect in rtl["labels"].items():
        require(abs(rect["width"] - result["layouts"][-1]["labels"][label]["width"]) <= 0.5, f"{name}.{label}: RTL width differs")
    reactivation = result["reactivation"]
    require(reactivation["state_unchanged"] is True and reactivation["steps"] >= 5,
            f"{name}: re-activation changed state: {reactivation.get('difference')}")
    return {"discovered": validate_order(result["pages"]), "title": state["title"]}


def sandbox_environment(sandbox, data_dirs, language):
    env = dict(os.environ, HOME=str(sandbox / "home"), XDG_DATA_HOME=str(sandbox / "data"),
               XDG_DATA_DIRS=data_dirs, XDG_CONFIG_HOME=str(sandbox / "config"), XDG_CONFIG_DIRS="/etc/xdg",
               XDG_CACHE_HOME=str(sandbox / "cache"), XDG_RUNTIME_DIR=str(sandbox / "runtime"),
               QML_DISABLE_DISK_CACHE="1", QT_QUICK_CONTROLS_STYLE="Basic", LANGUAGE=language,
               LANG="C.UTF-8", QT_QPA_PLATFORM="offscreen", QSG_RHI_BACKEND="software")
    for key in ("DBUS_SESSION_BUS_ADDRESS", "DISPLAY", "WAYLAND_DISPLAY", "LC_ALL", "LC_MESSAGES",
                "QML_IMPORT_PATH", "QML2_IMPORT_PATH", "QT_PLUGIN_PATH"):
        env.pop(key, None)
    return env


PAGE_SCENARIOS = (
    # name, LANGUAGE, install the compiled tr catalog, logo file present
    ("english", "en", False, True),
    ("turkish-catalog", "tr", True, True),
    ("turkish-missing-catalog", "tr", False, True),
    ("logo-missing", "en", False, False),
)


def run_pages(runner, base_pages):
    """Load each Ro page with the real discovery plugin and unchanged SetupModule."""
    results = {}
    for name in ro_page_names():
        scenarios = []
        for scenario, language, catalog, logo in PAGE_SCENARIOS:
            if not logo and name != "welcome":
                continue
            with tempfile.TemporaryDirectory(prefix="ro-plasma-harness-") as temporary:
                sandbox = Path(temporary)
                (sandbox / ".ro-harness-sandbox").touch()
                for directory in ("home", "data", "config", "cache", "runtime"):
                    (sandbox / directory).mkdir(mode=0o700)
                theme_uri = stage_theme(sandbox, logo=logo)
                staged = {other: stage_page(sandbox, other, theme_uri) for other in ro_page_names()}
                data_dirs = "/usr/share"
                if catalog:
                    data_dirs = f"{build_catalog(sandbox)}:{data_dirs}"
                env = sandbox_environment(sandbox, data_dirs, language)
                originals = {other: snapshot(path) for other, path in staged.items()}
                before = {part: snapshot(sandbox / part) for part in ("home", "data", "config")}
                args = [str(runner), "--page", name, "--weight", str(RO_PAGES[name]["weight"]), "--language", language,
                        "--card-widths", ",".join(str(width) for width in CARD_WIDTHS)]
                result = json.loads(command(args, env=env, timeout=120))
                after = {part: snapshot(sandbox / part) for part in ("home", "data", "config")}
                require(before == after, f"{name}/{scenario}: constructing the page changed HOME/XDG state")
                require(all(snapshot(path) == originals[other] for other, path in staged.items()),
                        f"{name}/{scenario}: page mutated its installed payload")
                translated = catalog and language == "tr"
                checked = check_page_result(name, result, translated, allow_logo_error=not logo)
                expected_pages = validate_order(base_pages + [RO_PAGES[other] for other in staged])
                require(checked["discovered"] == expected_pages, f"{name}/{scenario}: discovered order differs from expectation")
                scenarios.append({"scenario": scenario, "language": language, "catalog": catalog, "logo_file": logo,
                                  "title": checked["title"], "card_widths": list(CARD_WIDTHS), "rtl_checked": True,
                                  "reactivation_steps": result["reactivation"]["steps"],
                                  "has_onPageActivated": result["reactivation"]["has_onPageActivated"],
                                  "persistent_state_unchanged": True, "discovered": checked["discovered"]})
        results[name] = {"id": RO_PAGES[name]["id"], "weight": RO_PAGES[name]["weight"], "scenarios": scenarios}
    return results


def run(runner, cache, graphical=False):
    require(os.geteuid() != 0, "runtime probe must run as an unprivileged user")
    require(Path("/run/.containerenv").exists() or os.environ.get("RO_HARNESS_DISPOSABLE_VM") == "1",
            "runtime tests require an isolated container or disposable VM; host desktop is forbidden")
    require(runner.name == "ro-plasma-probe" and runner.is_file(), "--runner must be the separately built ro-plasma-probe; never pass the upstream wizard")
    if graphical:
        require(not Path("/run/.containerenv").exists() and os.environ.get("RO_HARNESS_DISPOSABLE_VM") == "1",
                "graphical evidence requires a disposable VM desktop")
        require(os.environ.get("WAYLAND_DISPLAY") or os.environ.get("DISPLAY"), "no graphical display; rendering unverified")
    verify_source(cache / f"source/plasma-setup-{VERSION}")
    report = {"schema_version": 1, "static": {"status": "passed", "order_fixture": contracts(), **installed()},
              "load": {"status": "unverified"}, "graphical": {"status": "unverified", "reason": "disposable VM graphical test not run"},
              "firstboot": {"status": "unverified", "reason": "PR-02 never executes upstream wizard or lifecycle"}}
    report["environment"] = command(["rpm", "-q", "qt6-qtbase", "qt6-qtdeclarative", "kf6-kpackage", "extra-cmake-modules"]).splitlines()
    results = []
    for weight in (1, 190):
        with tempfile.TemporaryDirectory(prefix="ro-plasma-harness-") as temporary:
            sandbox = Path(temporary)
            (sandbox / ".ro-harness-sandbox").touch()
            for name in ("home", "data", "config", "cache", "runtime"):
                (sandbox / name).mkdir(mode=0o700)
            sample = stage(sandbox, weight)
            original = snapshot(sample)
            env = dict(os.environ, HOME=str(sandbox / "home"), XDG_DATA_HOME=str(sandbox / "data"),
                       XDG_DATA_DIRS="/usr/share", XDG_CONFIG_HOME=str(sandbox / "config"),
                       XDG_CONFIG_DIRS="/etc/xdg", XDG_CACHE_HOME=str(sandbox / "cache"),
                       XDG_RUNTIME_DIR=os.environ.get("XDG_RUNTIME_DIR", str(sandbox / "runtime")) if graphical else str(sandbox / "runtime"),
                       QML_DISABLE_DISK_CACHE="1", QT_QUICK_CONTROLS_STYLE="Basic")
            if not graphical:
                env.update(QT_QPA_PLATFORM="offscreen", QSG_RHI_BACKEND="software")
                for key in ("DBUS_SESSION_BUS_ADDRESS", "DISPLAY", "WAYLAND_DISPLAY"):
                    env.pop(key, None)
            for key in ("QML_IMPORT_PATH", "QML2_IMPORT_PATH", "QT_PLUGIN_PATH"):
                env.pop(key, None)
            before = {name: snapshot(sandbox / name) for name in ("home", "data", "config")}
            args = [str(runner), str(weight)]
            if graphical:
                args += ["--render", str(sandbox / "frame.png")]
            result = json.loads(command(args, env=env, timeout=45))
            discovered = validate_order(result.get("pages", []))
            expected = validate_order(report["static"]["pages"] + [{"id": SAMPLE_ID, "weight": weight}])
            require(discovered == expected, "real KPackage discovery differs from pinned Fedora pages plus sample")
            after = {name: snapshot(sandbox / name) for name in ("home", "data", "config")}
            require(before == after, "double instantiation changed persistent HOME/data/config state")
            require(snapshot(sample) == original, "module mutated its installed payload")
            require(result.get("status") == "passed", "native load probe did not pass")
            if graphical:
                require((sandbox / "frame.png").is_file(), "graphical test did not save its frame")
                result["render"]["frame_sha256"] = sha(sandbox / "frame.png")
                # Keep reviewable frames outside the persistent state being checked.
                if os.environ.get("RO_HARNESS_EVIDENCE_DIR"):
                    evidence = Path(os.environ["RO_HARNESS_EVIDENCE_DIR"]).resolve()
                    evidence.mkdir(parents=True, exist_ok=True)
                    shutil.copyfile(sandbox / "frame.png", evidence / f"sample-weight-{weight}.png")
            # Removal is confined to the exact fresh package copied by this invocation.
            shutil.rmtree(sample)
            removed = json.loads(command([str(runner), "--absent"], env=env, timeout=20))
            require(removed.get("sample_absent") is True, "sample still discovered after removal")
            require(validate_order(removed.get("pages", [])) == validate_order(report["static"]["pages"]),
                    "removal changed upstream package discovery")
            results.append({"weight": weight, "persistent_state_unchanged": True, "removal_verified": True, **result})
    report["load"] = {"status": "passed", "scope": "Fedora KPackage loader + unmodified SRPM SetupModule linked into independent runner", "scenarios": results}
    report["pages"] = {"status": "passed",
                       "scope": "shipped Ro pages staged in a sandbox XDG_DATA_HOME with a pinned test-only Ro-Theme copy; offscreen, software rendering; KLocalizedContext provides i18nd",
                       "pages": run_pages(runner, report["static"]["pages"])}
    if graphical:
        report["graphical"] = {"status": "passed", "scope": "standalone sample rendered in disposable VM; upstream host card/lifecycle unverified"}
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("contracts", "prepare", "installed", "run"))
    parser.add_argument("--cache", type=Path, default=ROOT / ".cache/fedora-baseline")
    parser.add_argument("--runner", type=Path)
    parser.add_argument("--graphical", action="store_true")
    args = parser.parse_args()
    try:
        verify_baseline()
        if args.action == "contracts":
            result = {"static": "passed", "order_fixture": contracts(), "load": "unverified", "graphical": "unverified"}
        elif args.action == "prepare":
            result = {"verified_source": str(prepare(args.cache.resolve()))}
        elif args.action == "installed":
            result = installed()
        else:
            require(args.runner is not None, "run requires --runner PATH")
            result = run(args.runner.resolve(), args.cache.resolve(), args.graphical)
        print(json.dumps(result, indent=2))
    except (ContractError, OSError, ValueError, subprocess.SubprocessError) as error:
        detail = getattr(error, "stderr", None) or str(error)
        print(f"FAIL: {detail}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
