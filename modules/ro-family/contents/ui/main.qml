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

    // Shown in this order. Names follow the system language (no "Ro" suffix); icons come from
    // the installed packages through the icon theme.
    readonly property var apps: [
        { icon: "ro-store",
          name: i18ndc("org.ro.plasmasetup", "@title application name", "Software Store"),
          text: i18nd("org.ro.plasmasetup", "Find, install and update applications.") },
        { icon: "io.github.projectroasd.rocontrol",
          name: i18ndc("org.ro.plasmasetup", "@title application name", "Hardware Center"),
          text: i18nd("org.ro.plasmasetup", "Watch your hardware, control the fans and install drivers.") },
        { icon: "ro-assist",
          name: i18ndc("org.ro.plasmasetup", "@title application name", "Welcome"),
          text: i18nd("org.ro.plasmasetup", "A short tour of your new desktop and its first steps.") },
        { icon: "ro-gallery",
          name: i18ndc("org.ro.plasmasetup", "@title application name", "Gallery"),
          text: i18nd("org.ro.plasmasetup", "Your photos and videos in one place.") },
        { icon: "org.roasd.RoMusic",
          name: i18ndc("org.ro.plasmasetup", "@title application name", "Music"),
          text: i18nd("org.ro.plasmasetup", "Play and organize your music library.") },
        { icon: "org.ro_asd.ro_screenshot",
          name: i18ndc("org.ro.plasmasetup", "@title application name", "Screenshot"),
          text: i18nd("org.ro.plasmasetup", "Capture the whole screen, a window or a region.") },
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
        // Two columns of cards; one when the page is too narrow for two readable cards.
        readonly property int columns: panel.width >= Kirigami.Units.gridUnit * 24 ? 2 : 1

        implicitWidth: referenceWidth
        implicitHeight: column.implicitHeight

        ColumnLayout {
            id: column
            objectName: "ro-family-column"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -parent.height * 0.04
            width: Math.min(parent.width, page.referenceWidth * 1.2)
            spacing: Kirigami.Units.largeSpacing

            QQC2.Label {
                id: body
                objectName: "ro-family-body"
                Layout.fillWidth: true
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
                    delegate: AppCard {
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
                Layout.fillWidth: true
                text: i18nd("org.ro.plasmasetup",
                            "You will find all of them in the application menu.")
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                opacity: 0.8
            }
        }
    }

    // One application: icon, name and a single sentence, on the translucent card of the other Ro pages.
    component AppCard: Rectangle {
        id: card
        property string iconName
        property string title
        property string description

        implicitHeight: cardRow.implicitHeight + 2 * Kirigami.Units.largeSpacing
        radius: Kirigami.Units.cornerRadius * 2
        Kirigami.Theme.colorSet: Kirigami.Theme.View
        Kirigami.Theme.inherit: false
        color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.39)
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.12)

        Accessible.role: Accessible.StaticText
        Accessible.name: title
        Accessible.description: description

        RowLayout {
            id: cardRow
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.largeSpacing

            Kirigami.Icon {
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: Kirigami.Units.iconSizes.large
                Layout.preferredHeight: Kirigami.Units.iconSizes.large
                source: card.iconName
                fallback: "application-x-executable"
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: Kirigami.Units.smallSpacing

                QQC2.Label {
                    Layout.fillWidth: true
                    text: card.title
                    font.weight: Font.DemiBold
                    wrapMode: Text.Wrap
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    text: card.description
                    wrapMode: Text.Wrap
                    opacity: 0.8
                }
            }
        }
    }
}
