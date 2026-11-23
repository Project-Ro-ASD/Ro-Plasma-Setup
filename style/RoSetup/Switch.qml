// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.Switch {
    id: control

    readonly property bool dark: {
        const c = Kirigami.Theme.backgroundColor
        return (0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b) < 0.5
    }

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding,
                             implicitIndicatorHeight + topPadding + bottomPadding)

    padding: 0
    spacing: 10
    hoverEnabled: true
    opacity: enabled ? 1.0 : 0.42

    indicator: Rectangle {
        implicitWidth: 44
        implicitHeight: 24
        width: 44
        height: 24
        radius: 12

        x: control.text
           ? (control.mirrored ? control.width - width - control.rightPadding : control.leftPadding)
           : control.leftPadding + (control.availableWidth - width) / 2
        y: control.topPadding + (control.availableHeight - height) / 2

        color: {
            if (control.checked) {
                return Kirigami.Theme.highlightColor
            }
            return control.dark ? Qt.rgba(1, 1, 1, 0.15)
                                : Qt.rgba(15 / 255, 26 / 255, 51 / 255, 0.15)
        }
        border.width: 1
        border.color: {
            if (control.checked) {
                return Kirigami.Theme.highlightColor
            }
            return control.dark ? Qt.rgba(1, 1, 1, 0.25)
                                : Qt.rgba(15 / 255, 26 / 255, 51 / 255, 0.25)
        }

        Behavior on color {
            ColorAnimation { duration: 120 }
        }
        Behavior on border.color {
            ColorAnimation { duration: 120 }
        }

        // Thumb
        Rectangle {
            width: 18
            height: 18
            radius: 9
            color: "white"
            anchors.verticalCenter: parent.verticalCenter

            x: (control.checked !== control.mirrored) ? parent.width - width - 3 : 3

            Behavior on x {
                NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
            }
        }

        // Keyboard focus ring
        Rectangle {
            anchors.fill: parent
            anchors.margins: -4
            radius: 16
            color: "transparent"
            border.width: 2
            border.color: Kirigami.Theme.highlightColor
            visible: control.visualFocus
        }
    }

    contentItem: Text {
        leftPadding: control.indicator && !control.mirrored ? control.indicator.width + control.spacing : 0
        rightPadding: control.indicator && control.mirrored ? control.indicator.width + control.spacing : 0

        text: control.text
        font: control.font
        color: Kirigami.Theme.textColor
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignLeft
        verticalAlignment: Text.AlignVCenter
        visible: control.text !== ""
    }
}