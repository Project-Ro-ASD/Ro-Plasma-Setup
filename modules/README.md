# Ro-ASD Plasma Setup pages

Extra, read-only KPackage pages for KDE Plasma Setup
(`KPackageStructure: KDE/PlasmaSetup`, `X-KDE-ParentApp: org.kde.plasmasetup`).

| Directory         | Id                               | X-KDE-Weight | Position                        |
|-------------------|----------------------------------|--------------|---------------------------------|
| `welcome/`        | `org.ro.plasmasetup.welcome`     | 1            | After language, before keyboard |
| `ro-family/`      | `org.ro.plasmasetup.family`      | 110          | After upstream setup steps      |
| `ro-preferences/` | `org.ro.plasmasetup.preferences` | 130          | After `ro-family`               |
| `ro-ready/`       | `org.ro.plasmasetup.ready`       | 140          | Final step before finish        |

- **welcome**: multilingual greeting (`RoTheme.RoGreeting`) over the dawn
  scene, a welcome title, a short summary of the setup steps (keyboard,
  account, time, network), and a note that every choice can be changed later in
  System Settings.
- **ro-family** ("Meet the Ro family"): a shelf of tiles (four per row, two on a
  narrow page) for the applications Ro-ASD adds
  to the system (Software Store, Hardware Center, Welcome, Gallery, Music,
  Screenshot, Files, System Settings), each with its icon, name and one
  sentence. Informational only; a card opens nothing.
- **ro-preferences** ("Preferences"): up to three applications in each of six
  categories (browser, online music, messaging, local AI, office, games), all
  multiple choice. The applications, names and icons come from the Ro-Store
  first-boot catalog (`/usr/share/ro-store/firstboot/catalog-v1.json`); without
  it the page is hidden. Choices are written at once to
  `/var/lib/ro-asd/firstboot/apps/selection-v1.json` by `RoAppsUtil` (patch
  0010); the first-boot service installs them after Finish (RPM first, else
  Flatpak) and removes a preinstalled Firefox/LibreOffice only after its
  replacement is installed. Development catalog: `tests/fixtures/firstboot-catalog/`.
- **ro-ready** ("Ready to begin"): the final page, with Finish (upstream's
  "finished" page is hidden). A summary of the language, keyboard, time zone and
  account, and a scrolling list of the applications to install.

The pages sit over the shared `RoTheme.DawnScene` backdrop drawn by the wizard
shell and take their text colors from `Kirigami.Theme`.

## Install

- Pages: `/usr/share/plasma/packages/org.ro.plasmasetup.<name>/`
- Catalog: `/usr/share/locale/<locale>/LC_MESSAGES/org.ro.plasmasetup.mo`
  (text domain `org.ro.plasmasetup`, read through `i18nd`). Sources are in
  `po/`: `org.ro.plasmasetup.pot` and `tr.po`.
- Package: `ro-plasma-setup-pages` (noarch, QML only), built from
  `packaging/fedora/plasma-setup.spec`. `plasma-setup` recommends it.

## Dependencies

- `ro-theme >= 2.0.4` (`RoGreeting` starts from the chosen language). The page imports the noarch directory module
  `file:///usr/share/ro-theme/qml/org/ro/theme` (PSU-05) and uses
  `DawnScene`, `RoGreeting` and `RoTokens`. The module is not copied here.
  The tests use a pinned, test-only copy under `tests/fixtures/ro-theme/` and
  point a staged copy of the page at it; the shipped page keeps the system path.
- The Plasma Setup build certified for this release (`6.8.4-1.fc44`), plus the
  Qt Quick, Qt Quick Controls, Qt Quick Layouts, Qt Quick Shapes and Kirigami
  QML modules, and KI18n for `i18nd`.

## Rules

- **No writes.** The page writes no files, config or KConfig, starts no
  processes, and has no side effects in constructors or `Component.onCompleted`.
  Plasma Setup builds each page twice (once for discovery, once for display).
- It uses only the public `available`, `nextEnabled` and `contentItem`
  properties, and reads `cardWidth` for sizing. It does not use `.private`
  imports, look into the host's internals, or override `org.kde.*`.
- It defines no `onPageActivated()`. The host may call that hook on forward
  movement and on Back (6.8.2), so any future hook must be idempotent.
- Every string goes through `i18nd("org.ro.plasmasetup", ...)`, with whole
  sentences and no concatenation. Metadata carries `Name[tr]`/`Description[tr]`.
- Removing the page leaves the upstream setup flow working.
