// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.TextField {
    id: control

    // Dark/light detection: background color luminance
    readonly property bool dark: {
        const c = Kirigami.Theme.backgroundColor
        return (0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b) < 0.5
    }

    implicitWidth: Math.max(280,
                            implicitBackgroundWidth + leftInset + rightInset,
                            placeholder.implicitWidth + leftPadding + rightPadding)
    implicitHeight: 40

    // Fixed values (not bindings): subclasses (ActionTextField / PasswordField)
    // can override rightPadding to make room for action buttons.
    padding: 0
    leftPadding: 14
    rightPadding: 14

    verticalAlignment: TextInput.AlignVCenter
    horizontalAlignment: Text.AlignLeft

    color: Kirigami.Theme.textColor
    selectionColor: Kirigami.Theme.highlightColor
    selectedTextColor: Kirigami.Theme.highlightedTextColor
    placeholderTextColor: Qt.rgba(Kirigami.Theme.textColor.r,
                                  Kirigami.Theme.textColor.g,
                                  Kirigami.Theme.textColor.b,
                                  0.45)

    selectByMouse: true
    hoverEnabled: true
    opacity: enabled ? 1.0 : 0.42

    Text {
        id: placeholder
        x: control.leftPadding
        y: control.topPadding
        width: control.width - control.leftPadding - control.rightPadding
        height: control.height - control.topPadding - control.bottomPadding

        text: control.placeholderText
        font: control.font
        color: control.placeholderTextColor
        horizontalAlignment: Text.AlignLeft
        verticalAlignment: control.verticalAlignment
        elide: Text.ElideRight
        visible: !control.length && !control.preeditText
    }

    background: Rectangle {
        id: bg
        radius: 12

        color: {
            if (control.dark) {
                return control.hovered ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.07)
            }
            return control.hovered ? Qt.rgba(1, 1, 1, 0.80) : Qt.rgba(1, 1, 1, 0.70)
        }

        border.width: control.activeFocus ? 2 : 1
        border.color: {
            if (control.activeFocus) {
                return Kirigami.Theme.highlightColor
            }
            return control.dark ? Qt.rgba(1, 1, 1, 0.22)
                                : Qt.rgba(15 / 255, 26 / 255, 51 / 255, 0.20)
        }

        Behavior on color {
            ColorAnimation { duration: 120 }
        }
        Behavior on border.color {
            ColorAnimation { duration: 120 }
        }
        Behavior on border.width {
            NumberAnimation { duration: 120 }
        }

        // Focus ring: 3 px outside the border, at the bottom
        Rectangle {
            z: -1
            anchors.fill: parent
            anchors.margins: -3
            radius: 15
            color: "transparent"
            border.width: 3
            border.color: Qt.rgba(Kirigami.Theme.highlightColor.r,
                                  Kirigami.Theme.highlightColor.g,
                                  Kirigami.Theme.highlightColor.b,
                                  0.25)
            opacity: control.activeFocus ? 1.0 : 0.0
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation { duration: 120 }
            }
        }
    }
}