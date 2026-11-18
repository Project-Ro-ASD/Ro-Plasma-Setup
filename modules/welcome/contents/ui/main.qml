// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Project Ro-ASD

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasmasetup.components as PlasmaSetupComponents
import "file:///usr/share/ro-theme/qml/org/ro/theme" as RoTheme

// Informational introduction page. It holds no state and has no side effects,
// so it is safe to construct for both discovery and display.
PlasmaSetupComponents.SetupModule {
    id: root
    objectName: "ro-welcome-module"

    available: true
    nextEnabled: true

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

        HoverHandler {
            id: pointer
            objectName: "ro-welcome-pointer"
        }

        // Full-bleed background. Clipping is limited to the scene so the
        // hill layers' overscan stays inside, and the text is never clipped.
        Item {
            id: sceneClip
            anchors.fill: parent
            clip: true
            Accessible.ignored: true

            RoTheme.DawnScene {
                id: scene
                objectName: "ro-welcome-scene"
                anchors.fill: parent
                progress: 0
                dark: page.darkScheme
                pointerX: pointer.hovered && page.width > 0
                          ? Math.max(-1, Math.min(1, pointer.point.position.x / page.width * 2 - 1))
                          : 0
                pointerY: pointer.hovered && page.height > 0
                          ? Math.max(-1, Math.min(1, pointer.point.position.y / page.height * 2 - 1))
                          : 0
                // The page has no interactive elements.
                highlight: false
                reducedMotion: Kirigami.Units.longDuration === 0
            }
        }

        Rectangle {
            id: panel
            objectName: "ro-welcome-panel"
            anchors.centerIn: parent
            width: Math.max(0, Math.min(page.width > 0 ? page.width : page.referenceWidth,
                                        page.referenceWidth) - 2 * page.outerMargin)
            implicitHeight: column.implicitHeight + 2 * RoTheme.RoTokens.spaceXl
            radius: RoTheme.RoTokens.radiusPanel
            color: Qt.rgba(page.backgroundColor.r, page.backgroundColor.g,
                           page.backgroundColor.b, RoTheme.RoTokens.opacityGlass)
            border.width: RoTheme.RoTokens.borderWidth
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g,
                                  Kirigami.Theme.textColor.b, RoTheme.RoTokens.opacityFrameEdge)

            ColumnLayout {
                id: column
                objectName: "ro-welcome-column"
                anchors.fill: parent
                anchors.margins: RoTheme.RoTokens.spaceXl
                spacing: RoTheme.RoTokens.spaceMd

                Image {
                    id: logo
                    objectName: "ro-welcome-logo"
                    readonly property real logoSize: Math.min(Kirigami.Units.gridUnit * 4,
                                                              page.referenceWidth * 0.25)
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: logoSize
                    Layout.preferredHeight: logoSize
                    Layout.bottomMargin: RoTheme.RoTokens.spaceSm
                    source: RoTheme.RoBrand.logo
                    sourceSize: Qt.size(Kirigami.Units.gridUnit * 8, Kirigami.Units.gridUnit * 8)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                    mipmap: true
                    // Drop out of the layout if the logo file is missing.
                    visible: status !== Image.Error
                    Accessible.role: Accessible.Graphic
                    Accessible.name: i18nd("org.ro.plasmasetup", "Ro-ASD logo")
                }

                Kirigami.Heading {
                    id: title
                    objectName: "ro-welcome-title"
                    Layout.fillWidth: true
                    level: 1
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
