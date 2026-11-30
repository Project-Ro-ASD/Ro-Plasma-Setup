# PR-03: Ro rebuild of plasma-setup 6.8.2 architecture

Date: 2026-11-23 (Europe/Istanbul)

Status: implemented; validation pending

Target: Fedora 44, `plasma-setup-6.8.2-1.fc44`

## Why a rebuild

PR-01 chose a separate customization package with KPackage pages first and
assumed that further branding would need small upstream presentation hooks.
Those hooks do not exist. The landing screen, wizard shell, control style and
the account/hostname layout are compiled QML, so a resource RPM cannot change
them. PR-03 therefore takes the next step: rebuild Fedora's `plasma-setup`
6.8.2 in this repository with seven Ro patches. The decision is recorded in
Ro-Theme-Docs 26: rebuild in the Ro repository, check upstream weekly.
Upstream still owns account creation, authentication, session handling and
Finish. A rebuild moves source and Fedora patch tracking into this repository.

## File layout

```text
upstream/plasma-setup-6.8.2/   unmodified copies of the patched files
ro/plasma-setup/               Ro versions of those files + src/qml/ro/*.qml
  src/qml/ro/CONTRACT.md       shell component contract
tools/make-patches.py          generates patches/plasma-setup/*.patch; --check
patches/plasma-setup/          0001..0007, in spec order
packaging/fedora/              Fedora 6.8.2 spec, Fedora patches, Ro patches
style/RoSetup/                 Qt Quick Controls style (org.kde.desktop fallback)
containers/Containerfile.build rpmbuild in Fedora 44
tests/check-patches.sh         applies every spec patch with fuzz 0
reference/psu-07/              approved prototype; not shipped
modules/                       welcome page + empty ro-family/system/preferences/ready
```

`upstream/` holds only the files a patch touches. `ro/` mirrors those relative
paths; new Ro files live only in `ro/`. The spec keeps Fedora's two downstream
patches (`Patch1001`, `Patch1002`) and adds Ro's `Patch2001`–`Patch2007`,
the RoSetup style as `Source10`–`Source12`, and `Requires: ro-theme >= 2.0.4`.
The `modules/` pages are separate KPackages; their content is owned elsewhere.

## Patches

| Patch | Change |
| --- | --- |
| `0001-ro-wizard-shell` | Replaces the compiled shell: transparent card, `RoBackdrop`, `RoMeasure`, `RoNavFooter`, `RoExit`; adds and registers `src/qml/ro/*.qml`. |
| `0002-ro-landing-backdrop` | Hides the landing page's own Next wallpaper so the shared backdrop is visible; nothing else changes. |
| `0003-ro-controls-style` | `main.cpp` selects the RoSetup style when installed, falls back to `org.kde.desktop`, and adds the Ro import paths. |
| `0004-ro-account-hostname-layout` | Account and hostname pages become a single column; controller calls and strings are unchanged. |
| `0005-ro-finished-page` | Hides the KDE mascot on the final page. |
| `0006-ro-translucent-lists` | Language, keyboard and "Before we get started" lists and cards at 39 % opacity, so the scene shows through. |
| `0007-ro-time-page` | Replaces the world map with a detect-and-confirm card and a searchable city list (PSU-08). `TimeUtil` gains `zones()`, `zoneInfo()`, `guessTimeZone()`, `localTime()`, `localDate()`, `ntp`/`canNtp`; links `KF6::I18nLocaleData`. Adds new, still untranslated strings. |

`src/qml/ro/CONTRACT.md` describes the four shell components and their limits:
no shaders, reduced motion honoured, only upstream strings.

## Changing a patch

1. Edit the file under `ro/plasma-setup/` (never `upstream/`).
2. `python3 tools/make-patches.py` regenerates `patches/plasma-setup/*.patch`.
3. `bash tests/check-patches.sh` runs `--check` and applies every spec patch,
   in order, to a fresh upstream tarball.

A patch is the diff of one fixed path group in `tools/make-patches.py`; adding
a file means adding it to `ro/` and, if it is a new directory, to `GROUPS`.

## Updating to a new upstream version

1. Unpack the new release and copy the files the patches touch to
   `upstream/plasma-setup-<ver>/`.
2. Three-way merge each `ro/` file with the new upstream file; keep Ro changes
   and resolve upstream drift by hand.
3. Update `VERSION` in `tools/make-patches.py`, the spec `Version:`, and the
   paths in this document.
4. Regenerate the patches, run `bash tests/check-patches.sh`, then the tests
   and the container build.

Fedora's two patches are refreshed separately; if either changes, check the
affected `ro/` files for overlap.

## Runtime dependencies

- `ro-theme >= 2.0.4`: QML module `org.ro.theme` at `/usr/share/ro-theme/qml`
  (`DawnScene`, `RoNavButton`, `RoGreeting`, `RoTokens`).
- Look-and-feel `org.ro.dark` / `org.ro.light`, for the splash
  `contents/splash/wallpaper-blur.jpg` used by the Finish transition.
- Fedora's Plasma Setup runtime dependencies, including the Qt Quick Controls
  and Kirigami QML modules and `ro-plasma-setup`'s own RoSetup style.

## Known open points

- Fedora's `plasma-setup-select-fedora-lookandfeel.patch` still selects
  Fedora's look-and-feel. Ro look-and-feel selection is a later change.
- Sound is deferred.
- The splash fade-in from black at the hand-off to the session is undecided.
