// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Project Ro-ASD

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasmasetup.components as PlasmaSetupComponents
import org.kde.plasmasetup.languageutil as Language
import "file:///usr/share/ro-theme/qml/org/ro/theme" as RoTheme

// Informational introduction page. It holds no state and has no side effects,
// so it is safe to construct for both discovery and display.
PlasmaSetupComponents.SetupModule {
    id: root
    objectName: "ro-welcome-module"

    available: true
    nextEnabled: true

    // All pages are built at startup; the greeting waits until this page is shown, then
    // starts from the language chosen on the language page.
    property bool shown: false

    function onPageActivated(): void {
        shown = true;
        greeting.restart();
    }

    contentItem: Item {
        id: page
        objectName: "ro-welcome-content"

        // The host supplies cardWidth. This page only reads it to size its own content.
        readonly property real referenceWidth: root.cardWidth > 0 ? root.cardWidth : Kirigami.Units.gridUnit * 30
        readonly property real outerMargin: RoTheme.RoTokens.spaceXl
        readonly property color backgroundColor: Kirigami.Theme.backgroundColor
        // Rec. 709 luma of the sRGB background color.
        readonly property bool darkScheme: (0.2126 * backgroundColor.r
                                            + 0.7152 * backgroundColor.g
                                            + 0.0722 * backgroundColor.b) < 0.5

        implicitWidth: referenceWidth
        implicitHeight: Math.max(panel.implicitHeight + 2 * outerMargin, referenceWidth * 0.5)

        // The wizard draws the full-screen scene; the page holds only the greeting and text.
        Rectangle {
            id: panel
            objectName: "ro-welcome-panel"
            anchors.horizontalCenter: parent.horizontalCenter
            // Vertically centered in the page area, slightly raised to leave room for the hills.
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -parent.height * 0.06
            width: Math.max(0, Math.min(page.width > 0 ? page.width : page.referenceWidth,
                                        page.referenceWidth) - 2 * page.outerMargin)
            implicitHeight: column.implicitHeight + 2 * RoTheme.RoTokens.spaceXl
            radius: RoTheme.RoTokens.radiusPanel
            color: "transparent"
            border.width: 0
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g,
                                  Kirigami.Theme.textColor.b, RoTheme.RoTokens.opacityFrameEdge)

            ColumnLayout {
                id: column
                objectName: "ro-welcome-column"
                anchors.fill: parent
                anchors.margins: RoTheme.RoTokens.spaceXl
                spacing: RoTheme.RoTokens.spaceMd

                // Multilingual animated greeting (Merhaba, Hello, Bonjour…).
                RoTheme.RoGreeting {
                    id: greeting
                    objectName: "ro-welcome-greeting"
                    Layout.alignment: Qt.AlignHCenter
                    Layout.bottomMargin: RoTheme.RoTokens.spaceLg
                    fontPixelSize: Kirigami.Units.gridUnit * 4
                    textColor: Kirigami.Theme.textColor
                    reducedMotion: Kirigami.Units.longDuration === 0
                    language: Language.LanguageUtil.currentLanguage
                    running: root.shown && page.visible
                    // the page slides in for 850 ms; the first word opens once it has settled
                    startDelay: 700
                }

                Kirigami.Heading {
                    id: title
                    objectName: "ro-welcome-title"
                    Layout.fillWidth: true
                    level: 2
                    text: i18nd("org.ro.plasmasetup", "Welcome to Ro-ASD")
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignHCenter
                    Accessible.role: Accessible.Heading
                }

                QQC2.Label {
                    id: body
                    objectName: "ro-welcome-body"
                    Layout.fillWidth: true
                    text: i18nd("org.ro.plasmasetup",
                                "A few short steps will set up your computer: keyboard, account, time and network.")
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignHCenter
                }

                QQC2.Label {
                    id: hint
                    objectName: "ro-welcome-hint"
                    Layout.fillWidth: true
                    text: i18nd("org.ro.plasmasetup",
                                "You can change every choice later in System Settings.")
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }
}
