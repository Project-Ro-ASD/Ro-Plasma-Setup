// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

/*!
 * Small accessibility menu on the landing screen.
 *
 * A round glass button (same look as SessionMenu) opens a popup with the
 * reduced motion, large text and screen reader switches. The values live in
 * Wizard.qml; this component only displays them and emits the toggles.
 */
Item {
    id: root

    property bool reducedMotion: false
    property bool largeText: false
    property bool screenReader: false

    signal reducedMotionToggled(bool enabled)
    signal largeTextToggled(bool enabled)
    signal screenReaderToggled(bool enabled)

    // Same glass colours as SessionMenu (dawn scene: night or day sky).
    readonly property color backgroundColor: Kirigami.Theme.backgroundColor
    readonly property bool dark: (0.2126 * backgroundColor.r + 0.7152 * backgroundColor.g
                                  + 0.0722 * backgroundColor.b) < 0.5

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    AbstractButton {
        id: button

        // implicit, so the Row next to SessionMenu reserves its place
        implicitWidth: 44
        implicitHeight: 44
        hoverEnabled: true
        text: i18nc("@action:button", "Accessibility")
        Accessible.name: text
        ToolTip.visible: hovered && !menu.opened
        ToolTip.delay: Kirigami.Units.toolTipDelay
        ToolTip.text: text

        scale: pressed ? 0.97 : (hovered ? 1.03 : 1.0)
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        background: Rectangle {
            radius: height / 2
            color: root.dark ? Qt.rgba(1, 1, 1, 0.10 + (button.hovered ? 0.08 : 0))
                             : Qt.rgba(1, 1, 1, 0.62 + (button.hovered ? 0.12 : 0))
            border.width: button.visualFocus ? 2 : 1
            border.color: button.visualFocus ? Kirigami.Theme.highlightColor
                        : (root.dark ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(1, 1, 1, 0.85))
        }

        contentItem: Item {
            Kirigami.Icon {
                anchors.centerIn: parent
                width: Kirigami.Units.iconSizes.small
                height: width
                source: "preferences-desktop-accessibility-symbolic"
                color: root.dark ? "#FFFFFF" : "#0F1A33"
                isMask: true
            }
        }

        onClicked: menu.opened ? menu.close() : menu.open()

        Keys.onEnterPressed: clicked()
        Keys.onReturnPressed: clicked()
        Keys.onDownPressed: menu.open()
    }

    Popup {
        id: menu

        parent: button
        x: Math.round((button.width - width) / 2)
        y: -height - Kirigami.Units.smallSpacing
        margins: Kirigami.Units.gridUnit // stay inside the window near its edge
        width: Kirigami.Units.gridUnit * 16
        padding: Kirigami.Units.largeSpacing
        modal: false
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.Window

        onOpened: reducedMotionSwitch.forceActiveFocus(Qt.TabFocusReason)

        background: Rectangle {
            radius: Kirigami.Units.cornerRadius * 2
            color: Kirigami.Theme.backgroundColor
            border.width: 1
            border.color: Kirigami.Theme.disabledTextColor
        }

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing

            Label {
                Layout.fillWidth: true
                text: i18nc("@action:button", "Accessibility")
                font.weight: Font.DemiBold
                color: Kirigami.Theme.textColor
                Accessible.name: text
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                Label {
                    Layout.fillWidth: true
                    text: i18nc("@option:check", "Reduce motion")
                    wrapMode: Text.Wrap
                    color: Kirigami.Theme.textColor
                }

                Switch {
                    id: reducedMotionSwitch
                    checked: root.reducedMotion
                    Accessible.name: i18nc("@option:check", "Reduce motion")
                    onToggled: root.reducedMotionToggled(checked)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                Label {
                    Layout.fillWidth: true
                    text: i18nc("@option:check", "Large text")
                    wrapMode: Text.Wrap
                    color: Kirigami.Theme.textColor
                }

                Switch {
                    id: largeTextSwitch
                    checked: root.largeText
                    Accessible.name: i18nc("@option:check", "Large text")
                    onToggled: root.largeTextToggled(checked)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                Label {
                    Layout.fillWidth: true
                    text: i18nc("@option:check", "Screen reader")
                    wrapMode: Text.Wrap
                    color: Kirigami.Theme.textColor
                }

                Switch {
                    id: screenReaderSwitch
                    checked: root.screenReader
                    Accessible.name: i18nc("@option:check", "Screen reader")
                    onToggled: root.screenReaderToggled(checked)
                }
            }
        }
    }
}
