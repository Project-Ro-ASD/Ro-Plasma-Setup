// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Project Ro-ASD

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasmasetup.components as PlasmaSetupComponents

// "Meet the Ro family": introduces the applications Ro-ASD adds to the system.
// Informational only: it holds no state and has no side effects, and a card opens nothing.
PlasmaSetupComponents.SetupModule {
    id: root
    objectName: "ro-family-module"

    available: true
    nextEnabled: true
    // The wizard gives the page the width for four tiles in a row
    readonly property bool roWidePage: true

    // Shown in this order. Names follow the system language (no "Ro" suffix); icons come from
    // the installed packages through the icon theme.
    readonly property var apps: [
        { icon: "ro-store",
          name: i18ndc("org.ro.plasmasetup", "@title application name", "Software Store"),
          text: i18nd("org.ro.plasmasetup", "Find, install and update applications.") },
        { icon: "io.github.projectroasd.rocontrol",
          name: i18ndc("org.ro.plasmasetup", "@title application name", "Hardware Center"),
          text: i18nd("org.ro.plasmasetup", "Watch your hardware, manage the fans and drivers.") },
        { icon: "ro-assist",
          name: i18ndc("org.ro.plasmasetup", "@title application name", "Welcome"),
          text: i18nd("org.ro.plasmasetup", "A short tour of your new desktop.") },
        { icon: "ro-gallery",
          name: i18ndc("org.ro.plasmasetup", "@title application name", "Gallery"),
          text: i18nd("org.ro.plasmasetup", "Your photos and videos in one place.") },
        { icon: "org.roasd.RoMusic",
          name: i18ndc("org.ro.plasmasetup", "@title application name", "Music"),
          text: i18nd("org.ro.plasmasetup", "Play and organize your music library.") },
        { icon: "org.ro_asd.ro_screenshot",
          name: i18ndc("org.ro.plasmasetup", "@title application name", "Screenshot"),
          text: i18nd("org.ro.plasmasetup", "Capture the screen, a window or a region.") },
        { icon: "org.kde.dolphin",
          name: i18ndc("org.ro.plasmasetup", "@title application name", "Files"),
          text: i18nd("org.ro.plasmasetup", "Browse and organize your files.") },
        { icon: "preferences-system",
          name: i18ndc("org.ro.plasmasetup", "@title application name", "System Settings"),
          text: i18nd("org.ro.plasmasetup", "Adjust your computer to suit you.") }
    ]

    contentItem: Item {
        id: page
        objectName: "ro-family-content"

        // The host supplies cardWidth. This page only reads it to size its own content.
        readonly property real referenceWidth: root.cardWidth > 0 ? root.cardWidth : Kirigami.Units.gridUnit * 30
        // A shelf of tiles: four in a row on a wide page, two on a narrow one.
        readonly property int columns: column.width >= Kirigami.Units.gridUnit * 40 ? 4 : 2

        implicitWidth: referenceWidth
        implicitHeight: column.implicitHeight

        ColumnLayout {
            id: column
            objectName: "ro-family-column"
            anchors.horizontalCenter: parent.horizontalCenter
            // Centred when it fits; from the top when it is taller, so the wizard scrolls it
            y: Math.max(0, (parent.height - implicitHeight) / 2)
            width: Math.min(parent.width, Kirigami.Units.gridUnit * 50)
            spacing: Kirigami.Units.largeSpacing

            QQC2.Label {
                id: body
                objectName: "ro-family-body"
                Layout.fillWidth: true
                Layout.bottomMargin: Kirigami.Units.largeSpacing
                text: i18nd("org.ro.plasmasetup",
                            "Ro-ASD comes with applications of its own. Here are the ones you will meet first:")
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
            }

            GridLayout {
                id: panel
                objectName: "ro-family-panel"
                Layout.fillWidth: true
                columns: page.columns
                columnSpacing: Kirigami.Units.largeSpacing
                rowSpacing: Kirigami.Units.largeSpacing

                Repeater {
                    model: root.apps
                    delegate: AppTile {
                        required property var modelData
                        required property int index
                        objectName: "ro-family-card-" + index
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1 // equal columns
                        Layout.fillHeight: true
                        iconName: modelData.icon
                        title: modelData.name
                        description: modelData.text
                    }
                }
            }

            QQC2.Label {
                id: hint
                objectName: "ro-family-hint"
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: column.width
                Layout.topMargin: Kirigami.Units.largeSpacing
                text: i18nd("org.ro.plasmasetup",
                            "You will find all of them in the application menu.")
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                // The sun can stand behind this line; keep it readable
                padding: Kirigami.Units.smallSpacing
                background: Rectangle {
                    radius: Kirigami.Units.cornerRadius
                    color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.6)
                }
            }
        }
    }

    // One application as a tile: large icon, name and a single sentence, centred,
    // on the translucent card of the other Ro pages.
    component AppTile: Rectangle {
        id: tile
        property string iconName
        property string title
        property string description

        implicitHeight: tileColumn.implicitHeight + 2 * Kirigami.Units.gridUnit
        radius: Kirigami.Units.cornerRadius * 3
        Kirigami.Theme.colorSet: Kirigami.Theme.View
        Kirigami.Theme.inherit: false
        color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.39)
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.10)

        Accessible.role: Accessible.StaticText
        Accessible.name: title
        Accessible.description: description

        ColumnLayout {
            id: tileColumn
            anchors.fill: parent
            anchors.margins: Kirigami.Units.gridUnit
            anchors.leftMargin: Kirigami.Units.largeSpacing
            anchors.rightMargin: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.largeSpacing

            Kirigami.Icon {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Kirigami.Units.gridUnit * 4
                Layout.preferredHeight: Kirigami.Units.gridUnit * 4
                source: tile.iconName
                fallback: "application-x-executable"
            }

            QQC2.Label {
                Layout.fillWidth: true
                text: tile.title
                font.weight: Font.DemiBold
                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.15
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
            }

            QQC2.Label {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Layout.fillHeight: true
                text: tile.description
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignTop
                font: Kirigami.Theme.smallFont
                opacity: 0.8
            }
        }
    }
}
