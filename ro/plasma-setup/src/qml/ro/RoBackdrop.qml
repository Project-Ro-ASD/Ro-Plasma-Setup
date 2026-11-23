// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import org.kde.kirigami as Kirigami
import org.ro.theme as RoTheme

/*!
 * Full-screen dawn scene shared by the landing page and every wizard step
 * (Ro-Theme-Docs 26, PSU-07).
 */
Item {
    id: backdrop

    property real progress: 0
    property bool finale: false
    property real hillDrop: 0
    property real contentBottom: -1
    readonly property Item scene: dawnScene

    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Window

    readonly property color _bg: Kirigami.Theme.backgroundColor
    readonly property bool _dark: (0.2126 * _bg.r + 0.7152 * _bg.g + 0.0722 * _bg.b) < 0.5

    // Passive hover tracking so DawnScene still receives taps on stars/moon
    HoverHandler {
        id: pointer
    }

    RoTheme.DawnScene {
        id: dawnScene
        anchors.fill: parent
        progress: backdrop.progress
        dark: backdrop._dark
        finale: backdrop.finale
        finaleStyle: 6
        sunStyle: 1
        hillDrop: backdrop.hillDrop
        contentBottom: backdrop.contentBottom
        reducedMotion: Kirigami.Units.longDuration === 0
        pointerX: pointer.hovered && backdrop.width > 0
            ? Math.max(-1, Math.min(1, pointer.point.position.x / backdrop.width * 2 - 1))
            : 0
        pointerY: pointer.hovered && backdrop.height > 0
            ? Math.max(-1, Math.min(1, pointer.point.position.y / backdrop.height * 2 - 1))
            : 0
    }
}
