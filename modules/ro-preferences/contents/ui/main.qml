// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Project Ro-ASD

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasmasetup.components as PlasmaSetupComponents
import org.kde.plasmasetup.roappsutil as Apps

// "Preferences": the applications to install after setup, a few per category.
// The page only records the choices (RoAppsUtil writes them to the selection file); the
// first-boot service installs them after Finish, removes a preinstalled application only
// once its replacement is installed, and sets the default applications.
PlasmaSetupComponents.SetupModule {
    id: root
    objectName: "ro-preferences-module"

    // Without the Ro-Store catalog there is nothing to offer: the page stays out of the wizard
    available: Apps.RoAppsUtil.available
    nextEnabled: true
    // The wizard gives the page the width for three cards in a row
    readonly property bool roWidePage: true

    // Order and wording are the page's; the applications in each category come from the catalog
    readonly property var categories: [
        { id: "browser",
          title: i18nd("org.ro.plasmasetup", "Browse Freely!"),
          subtitle: i18ndc("org.ro.plasmasetup", "@title application category", "Browser") },
        { id: "music",
          title: i18nd("org.ro.plasmasetup", "Catch the Rhythm!"),
          subtitle: i18ndc("org.ro.plasmasetup", "@title application category", "Online music") },
        { id: "chat",
          title: i18nd("org.ro.plasmasetup", "Stay in Touch!"),
          subtitle: i18ndc("org.ro.plasmasetup", "@title application category", "Messaging and social media") },
        { id: "ai",
          title: i18nd("org.ro.plasmasetup", "AI on Your Own Computer"),
          subtitle: i18ndc("org.ro.plasmasetup", "@title application category", "Local AI") },
        { id: "office",
          title: i18nd("org.ro.plasmasetup", "Get Things Done Easily"),
          subtitle: i18ndc("org.ro.plasmasetup", "@title application category", "Office") },
        { id: "games",
          title: i18nd("org.ro.plasmasetup", "Game Time!"),
          subtitle: i18ndc("org.ro.plasmasetup", "@title application category", "Game platforms") }
    ]

    contentItem: Item {
        id: page
        objectName: "ro-preferences-content"

        readonly property real referenceWidth: root.cardWidth > 0 ? root.cardWidth : Kirigami.Units.gridUnit * 30
        readonly property int columns: column.width >= Kirigami.Units.gridUnit * 36 ? 3
                                       : column.width >= Kirigami.Units.gridUnit * 24 ? 2 : 1

        implicitWidth: referenceWidth
        implicitHeight: column.implicitHeight

        ColumnLayout {
            id: column
            objectName: "ro-preferences-column"
            anchors.horizontalCenter: parent.horizontalCenter
            // Centred when it fits; from the top when it is taller, so the wizard scrolls it
            y: Math.max(0, (parent.height - implicitHeight) / 2)
            width: Math.min(parent.width, Kirigami.Units.gridUnit * 62)
            spacing: Kirigami.Units.largeSpacing

            QQC2.Label {
                id: body
                objectName: "ro-preferences-body"
                Layout.fillWidth: true
                text: i18nd("org.ro.plasmasetup",
                            "Tick what you would like; it is installed in the background once setup is finished.")
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
            }

            GridLayout {
                id: panel
                objectName: "ro-preferences-panel"
                Layout.fillWidth: true
                columns: page.columns
                columnSpacing: Kirigami.Units.largeSpacing
                rowSpacing: Kirigami.Units.largeSpacing

                Repeater {
                    // A category the catalog does not fill is left out
                    model: root.categories.filter(c => Apps.RoAppsUtil.apps(c.id).length > 0)
                    delegate: CategoryCard {
                        required property var modelData
                        objectName: "ro-preferences-" + modelData.id
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1 // equal columns
                        Layout.fillHeight: true
                        category: modelData.id
                        title: modelData.title
                        subtitle: modelData.subtitle
                    }
                }
            }

            QQC2.Label {
                id: hint
                objectName: "ro-preferences-hint"
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: column.width
                text: i18nd("org.ro.plasmasetup",
                            "These are our first suggestions. If what you are looking for is not here, you can find and install it in the Software Store.")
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

    // One category: a title in the Ro voice, what it is, its applications and what will happen
    component CategoryCard: Rectangle {
        id: card
        property string category
        property string title
        property string subtitle

        // Re-evaluated whenever a choice changes anywhere on the page
        readonly property int revision: Apps.RoAppsUtil.revision
        readonly property int chosen: (revision, Apps.RoAppsUtil.selectedCount(category))
        readonly property string preinstalled: Apps.RoAppsUtil.preinstalledApp(category)
        readonly property string replaced: (revision, Apps.RoAppsUtil.replacedApp(category))
        readonly property bool showDefault: Apps.RoAppsUtil.hasDefault(category) && chosen > 1

        implicitHeight: cardColumn.implicitHeight + 2 * Kirigami.Units.largeSpacing
        radius: Kirigami.Units.cornerRadius * 3
        Kirigami.Theme.colorSet: Kirigami.Theme.View
        Kirigami.Theme.inherit: false
        color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.39)
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.10)

        ColumnLayout {
            id: cardColumn
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Heading {
                Layout.fillWidth: true
                level: 4
                text: card.title
                wrapMode: Text.Wrap
            }

            QQC2.Label {
                Layout.fillWidth: true
                Layout.bottomMargin: Kirigami.Units.smallSpacing
                text: card.subtitle
                font: Kirigami.Theme.smallFont
                opacity: 0.7
                wrapMode: Text.Wrap
            }

            Repeater {
                model: Apps.RoAppsUtil.apps(card.category)
                delegate: AppChoice {
                    required property var modelData
                    Layout.fillWidth: true
                    appId: modelData.id
                    name: modelData.name
                    iconSource: modelData.icon
                    source: modelData.source
                    enabled: modelData.selectable
                }
            }

            // What will happen in this category: the default, a removal, or how many are installed.
            // Room for three small lines is kept even when it is empty, so ticking a box never
            // changes the card's height and the page does not jump
            FontMetrics {
                id: smallMetrics
                font: Kirigami.Theme.smallFont
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.minimumHeight: Math.max(smallMetrics.height * 3, changeButton.implicitHeight)
                Layout.maximumHeight: Layout.minimumHeight
                spacing: Kirigami.Units.smallSpacing

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    font: Kirigami.Theme.smallFont
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    text: {
                        const lines = [];
                        if (card.showDefault) {
                            lines.push(i18nd("org.ro.plasmasetup", "Default: %1",
                                             (card.revision, Apps.RoAppsUtil.name(Apps.RoAppsUtil.defaultApp(card.category)))));
                        }
                        if (card.replaced.length > 0) {
                            lines.push(i18nd("org.ro.plasmasetup", "%1 is removed once your choice is installed.",
                                             Apps.RoAppsUtil.name(card.replaced)));
                        } else if (card.preinstalled.length > 0 && card.chosen === 0) {
                            lines.push(i18nd("org.ro.plasmasetup", "Nothing ticked: %1 stays.",
                                             Apps.RoAppsUtil.name(card.preinstalled)));
                        } else if (card.preinstalled.length === 0 && card.chosen > 0) {
                            lines.push(i18ndp("org.ro.plasmasetup", "%1 application will be installed.",
                                              "%1 applications will be installed.", card.chosen));
                        }
                        return lines.join("\n");
                    }
                }

                QQC2.Button {
                    id: changeButton
                    visible: card.showDefault
                    flat: true
                    text: i18ndc("org.ro.plasmasetup", "@action:button choose another default application", "Change")
                    onClicked: Apps.RoAppsUtil.cycleDefault(card.category)
                }
            }

            Item {
                Layout.fillHeight: true
            }
        }
    }

    // One application: icon, name, where it comes from and a tick
    component AppChoice: QQC2.AbstractButton {
        id: choice
        property string appId
        property string name
        property string iconSource
        property string source

        // The state lives in RoAppsUtil; the button only asks it to change
        readonly property bool on: (Apps.RoAppsUtil.revision, Apps.RoAppsUtil.isSelected(appId))
        onClicked: Apps.RoAppsUtil.setSelected(appId, !on)

        Accessible.role: Accessible.CheckBox
        Accessible.name: name
        Accessible.description: badge.text
        Accessible.checkable: true
        Accessible.checked: on
        Accessible.onToggleAction: clicked()

        implicitHeight: row.implicitHeight + 2 * Kirigami.Units.smallSpacing
        padding: Kirigami.Units.smallSpacing
        leftPadding: Kirigami.Units.smallSpacing * 2
        rightPadding: Kirigami.Units.smallSpacing * 2
        opacity: enabled ? 1 : 0.75

        background: Rectangle {
            radius: Kirigami.Units.cornerRadius * 2
            color: choice.on ? Qt.alpha(Kirigami.Theme.highlightColor, 0.18)
                 : choice.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.06) : "transparent"
            border.width: choice.visualFocus || choice.on ? 1 : 0
            border.color: Qt.alpha(Kirigami.Theme.highlightColor, 0.7)
        }

        contentItem: RowLayout {
            id: row
            spacing: Kirigami.Units.largeSpacing

            Kirigami.Icon {
                Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                source: choice.iconSource
                fallback: "application-x-executable"
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                QQC2.Label {
                    Layout.fillWidth: true
                    text: choice.name
                    elide: Text.ElideRight
                }

                QQC2.Label {
                    id: badge
                    Layout.fillWidth: true
                    font: Kirigami.Theme.smallFont
                    elide: Text.ElideRight
                    color: choice.source === "installed" ? Kirigami.Theme.positiveTextColor
                         : choice.source === "soon" ? Kirigami.Theme.neutralTextColor
                         : Qt.alpha(Kirigami.Theme.textColor, 0.75)
                    text: choice.source === "installed" ? i18ndc("org.ro.plasmasetup", "@info:status application is preinstalled", "Installed")
                        : choice.source === "soon" ? i18ndc("org.ro.plasmasetup", "@info:status application not yet available", "Coming soon")
                        : choice.source === "rpm" ? "RPM" : "Flatpak"
                }
            }

            // Shows the state only; the whole row is the control
            Rectangle {
                implicitWidth: Kirigami.Units.iconSizes.small + 2
                implicitHeight: implicitWidth
                radius: Kirigami.Units.cornerRadius
                color: choice.on ? Kirigami.Theme.highlightColor : "transparent"
                border.width: 2
                border.color: choice.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, 0.5)

                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: Kirigami.Units.iconSizes.small - 2
                    height: width
                    visible: choice.on
                    source: "checkmark"
                    color: Kirigami.Theme.highlightedTextColor
                    isMask: true
                }
            }
        }
    }
}
