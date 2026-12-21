# Ro wizard shell components (contract)

These QML files are added to plasma-setup by patch 0001 and registered in the
`org.kde.plasmasetup` QML module (`src/CMakeLists.txt`, `qt_target_qml_sources`).
`Wizard.qml` instantiates them; each file owns one concern so they can be written
and reviewed independently. Visual reference: `reference/psu-07/Host.qml` (the
prototype of the whole shell) and Ro-Theme-Docs 26, PSU-07.

Shared rules:

- Qt 6 / Kirigami 6 QML only. No shaders, `MultiEffect` or `layer` (the setup
  session may run on the software renderer).
- Ro components come from `import org.ro.theme as RoTheme` (Ro-Theme package,
  `/usr/share/ro-theme/qml`): `RoTheme.DawnScene`, `RoTheme.RoNavButton`,
  `RoTheme.RoGreeting`.
- Reduced motion: `Kirigami.Units.longDuration === 0` means the user asked for
  less motion. Every Ro animation then has duration 0 / is skipped.
- Strings: only upstream strings via `i18nc(...)` with the exact upstream
  context and text. No new user-visible text in the shell.
- Comments in English, short. SPDX header: `SPDX-FileCopyrightText: Project Ro-ASD`,
  `SPDX-License-Identifier: GPL-2.0-or-later` (same licence as Wizard.qml).

## RoMeasure.qml (`QtObject`-like `Item`, no visuals)

Finds where each page's content ends so the scene keeps its hills below it.

```
property Item repeater          // Wizard's stepsRepeater
property Item reference         // item whose coordinates the results use (Wizard root)
property real viewHeight        // reference.height
property var bottoms: []        // bottoms[i]: content bottom of page i in reference coords, -1 = not measured
function measure(index)         // measure page `index` now (call when it becomes current and visible)
function contentBottom(index)   // bottoms[index] or -1
function dropFor(index)         // hill drop for page index: never smaller than for index - 1
```

## RoBackdrop.qml (`Item`, fills the window, behind everything)

The single full-screen dawn scene for the landing page and all steps.

```
property real progress          // 0 on landing / first page … 1 on the last page
property bool finale            // true on the final page
property real hillDrop          // 0.24 * progress: hills sink step by step, bottom on the last page
property real contentBottom     // from RoMeasure.contentBottom(currentIndex)
readonly property Item scene    // the RoTheme.DawnScene instance (RoExit calls scene.leave())
```

Binds `dark` from the window colour set (luminance of `Kirigami.Theme.backgroundColor`
in the `Window` set < 0.5), `finaleStyle: 6`, `sunStyle: 1`, pointer position from a
`HoverHandler` (normalised −1…1), `reducedMotion` per the shared rule.

## RoNavFooter.qml (`Item`, anchored to the bottom of the window)

Back bottom-left, Next / Finish bottom-right, `RoTheme.RoNavButton` variant 1
(Back: `primary: false`, Next/Finish: `primary: true`), margins `2 * Kirigami.Units.gridUnit`.

```
property bool onFinalPage
property bool nextEnabled       // root.currentModule.nextEnabled
property bool dark
signal backClicked()
signal nextClicked()
signal finishClicked()
property Item finishButton      // readonly alias, for focus on the final page
property Item backButton        // readonly alias, RoExit fades it
```

Labels and icons exactly as upstream: `i18nc("@action:button", "Back")` /
`arrow-left-symbolic`, `i18nc("@action:button", "Next")` / `arrow-right-symbolic`,
`i18nc("@action:button", "Finish")` / `dialog-ok-symbolic`. Next is hidden on the final
page and Finish shown, like upstream. Enter/Return click the focused button.

## RoExit.qml (`Item`, fills the window, above everything)

Plays the Finish transition, then tells Wizard to call upstream `finishFinalPage()`.

```
property Item content           // card with heading and pages (faded out)
property Item footer            // RoNavFooter (faded out)
property Item backdrop          // RoBackdrop (scene.leave(), scaled)
property bool dark
function start()
signal done()
```

Sequence (prototype `desktopExitAnim`, steps 1–2): content and footer fade to 0 in
400 ms; then together for 1200 ms InOutCubic: backdrop scale 1 → 1.08, the look-and-feel
splash blur image fades 0 → 1 and scales 1.12 → 1.0. Then `done()`. The image is
`/usr/share/plasma/look-and-feel/org.ro.dark/contents/splash/wallpaper-blur.jpg`
(`org.ro.light` when not dark). If it does not load, skip the morph and emit `done()`
after the fade. Reduced motion: hide content, emit `done()` at once.

## Wizard.qml hook (patch 0001) and LandingComponent.qml (patch 0002)

Wizard: page background transparent; one `RoBackdrop` at the bottom; the card
(`overlaySteps`) transparent, square, no clip, from the top edge down to the footer; Ro
heading (Inter DemiBold, 3 % of height); the page area is all the height above the footer.
A page is at least 50 % of the height (26 grid units on small screens) and as tall as its
`contentItem.implicitHeight`; what does not fit above the footer scrolls, with a scroll bar
and a down arrow. A page is 40 % of the width (at least 34 grid units); a module with
`readonly property bool roWidePage: true` gets up to 64 grid units. Pages whose list fills
the height give it a small `Layout.preferredHeight`, or the list's length makes the page tall;
upstream `stepFooter` hidden, `RoNavFooter` used instead; step slide 850 ms
InOutCubic; Finish → `RoExit.start()`, `onDone` → `finishFinalPage()`.

LandingComponent: its own wallpaper (`backgroundImage`, KDE "Next") is not shown, so
the shared `RoBackdrop` under it is visible; everything else unchanged.
