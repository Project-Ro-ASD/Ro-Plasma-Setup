# Ro-ASD Plasma Setup pages

Extra, read-only KPackage pages for KDE Plasma Setup
(`KPackageStructure: KDE/PlasmaSetup`, `X-KDE-ParentApp: org.kde.plasmasetup`).
This change contains the introduction page only. The overview page follows in a
separate change.

| Directory   | Id                           | X-KDE-Weight | Position                        |
|-------------|------------------------------|--------------|---------------------------------|
| `welcome/`  | `org.ro.plasmasetup.welcome` | 1            | After language, before keyboard |

- **welcome**: Ro-ASD logo, a welcome title, a list of the setup steps
  (keyboard, account, time, network), and a note that every choice can be
  changed later in System Settings.

The page uses `RoTheme.DawnScene` as the background (progress 0) and shows its
text on a translucent panel that takes its colors from `Kirigami.Theme`.

## Install

- Pages: `/usr/share/plasma/packages/org.ro.plasmasetup.<name>/`
- Catalog: `/usr/share/locale/<locale>/LC_MESSAGES/org.ro.plasmasetup.mo`
  (text domain `org.ro.plasmasetup`, read through `i18nd`). Sources are in
  `po/`: `org.ro.plasmasetup.pot` and `tr.po`.
- Package: noarch, QML only. Packaging itself is a later change; nothing here
  installs anything.

## Dependencies

- `ro-theme >= 2.0.3`. The page imports the noarch directory module
  `file:///usr/share/ro-theme/qml/org/ro/theme` (PSU-05) and uses
  `DawnScene`, `RoBrand.logo` and `RoTokens`. The module is not copied here.
  The tests use a pinned, test-only copy under `tests/fixtures/ro-theme/` and
  point a staged copy of the page at it; the shipped page keeps the system path.
- The Plasma Setup build certified for this release (`6.8.2-1.fc44`), plus the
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
