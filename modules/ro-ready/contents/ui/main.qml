// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Project Ro-ASD

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasmasetup
import org.kde.plasmasetup.components as PlasmaSetupComponents
import org.kde.plasmasetup.languageutil as Language
import org.kde.plasmasetup.roappsutil as Apps
import org.kde.plasmasetup.timeutil as Time

// "Ready to begin": the final page. A summary of the choices and of the applications the
// first-boot service will install; the wizard's Finish button is on this page (the upstream
// "finished" page is hidden by the Ro patch). Read-only: it changes nothing.
PlasmaSetupComponents.SetupModule {
    id: root
    objectName: "ro-ready-module"

    available: true
    nextEnabled: true
    // The wizard gives the page the width for two cards side by side
    readonly property bool roWidePage: true

    // The other pages are built at startup; the summary is read again each time this page shows
    property int shown: 0
    function onPageActivated(): void {
        shown++;
    }

    readonly property var rows: {
        root.shown; // re-read when the page is shown
        const result = [];
        const language = Language.LanguageUtil.currentLanguage;
        if (language.length > 0) {
            const native = Qt.locale(language).nativeLanguageName;
            result.push({ key: i18ndc("org.ro.plasmasetup", "@label summary", "Language"),
                          value: native.length > 0 ? native.charAt(0).toLocaleUpperCase() + native.slice(1) : language });
        }
        const layout = KeyboardUtil.layoutName;
        if (layout.length > 0) {
            const variant = KeyboardUtil.layoutVariant;
            result.push({ key: i18ndc("org.ro.plasmasetup", "@label summary", "Keyboard"),
                          value: layout.toUpperCase() + (variant.length > 0 ? " (" + variant + ")" : "") });
        }
        const zone = Time.TimeUtil.currentTimeZone;
        if (zone.length > 0) {
            result.push({ key: i18ndc("org.ro.plasmasetup", "@label summary", "Time zone"),
                          value: zone.split("/").pop().replace(/_/g, " ") });
        }
        if (!AccountController.hasExistingUsers && AccountController.username.length > 0) {
            const full = AccountController.fullName;
            result.push({ key: i18ndc("org.ro.plasmasetup", "@label summary", "Account"),
                          value: full.length > 0 ? full + " (" + AccountController.username + ")" : AccountController.username });
        }
        return result;
    }
    readonly property var installs: (Apps.RoAppsUtil.revision, root.shown, Apps.RoAppsUtil.toInstall())
    readonly property var removals: (Apps.RoAppsUtil.revision, root.shown, Apps.RoAppsUtil.toRemove())

    contentItem: Item {
        id: page
        objectName: "ro-ready-content"

        readonly property real referenceWidth: root.cardWidth > 0 ? root.cardWidth : Kirigami.Units.gridUnit * 30
        readonly property int columns: column.width >= Kirigami.Units.gridUnit * 36 && root.installs.length > 0 ? 2 : 1

        implicitWidth: referenceWidth
        implicitHeight: column.implicitHeight

        ColumnLayout {
            id: column
            objectName: "ro-ready-column"
            anchors.horizontalCenter: parent.horizontalCenter
            // Centred when it fits; from the top when it is taller, so the wizard scrolls it
            y: Math.max(0, (parent.height - implicitHeight) / 2)
            width: Math.min(parent.width, Kirigami.Units.gridUnit * 50)
            spacing: Kirigami.Units.largeSpacing

            QQC2.Label {
                id: body
                objectName: "ro-ready-body"
                Layout.fillWidth: true
                text: i18nd("org.ro.plasmasetup",
                            "Here is a summary of your choices. You can change all of them later in System Settings.")
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
            }

            GridLayout {
                id: panel
                objectName: "ro-ready-panel"
                Layout.fillWidth: true
                columns: page.columns
                columnSpacing: Kirigami.Units.largeSpacing
                rowSpacing: Kirigami.Units.largeSpacing

                SummaryCard {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    title: i18nd("org.ro.plasmasetup", "Your choices")

                    Repeater {
                        model: root.rows
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.largeSpacing

                            QQC2.Label {
                                text: modelData.key
                                opacity: 0.7
                            }
                            QQC2.Label {
                                Layout.fillWidth: true
                                text: modelData.value
                                horizontalAlignment: Text.AlignRight
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                SummaryCard {
                    visible: root.installs.length > 0
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    title: i18nd("org.ro.plasmasetup", "Applications to install")

                    // Scrolls when the list is long
                    QQC2.ScrollView {
                        id: appScroll
                        objectName: "ro-ready-apps"
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(appGrid.implicitHeight, Kirigami.Units.gridUnit * 7)
                        contentWidth: availableWidth
                        contentHeight: appGrid.implicitHeight
                        QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

                        GridLayout {
                            id: appGrid
                            width: appScroll.availableWidth
                            columns: 2
                            columnSpacing: Kirigami.Units.largeSpacing
                            rowSpacing: Kirigami.Units.smallSpacing

                            Repeater {
                                model: root.installs
                                delegate: RowLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    spacing: Kirigami.Units.smallSpacing

                                    Kirigami.Icon {
                                        Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                                        Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                                        source: modelData.icon
                                        fallback: "application-x-executable"
                                    }
                                    QQC2.Label {
                                        Layout.fillWidth: true
                                        text: modelData.name
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }
                    }

                    QQC2.Label {
                        Layout.fillWidth: true
                        Layout.topMargin: Kirigami.Units.smallSpacing
                        font: Kirigami.Theme.smallFont
                        opacity: 0.8
                        wrapMode: Text.Wrap
                        text: {
                            let text = i18nd("org.ro.plasmasetup",
                                             "They are installed in the background when you are online; a notification tells you when they are ready.");
                            if (root.removals.length > 0) {
                                text += " " + i18nd("org.ro.plasmasetup", "Removed after your choices are installed: %1.",
                                                    root.removals.join(", "));
                            }
                            return text;
                        }
                    }
                }
            }

            QQC2.Label {
                id: hint
                objectName: "ro-ready-hint"
                Layout.fillWidth: true
                text: AccountController.hasExistingUsers
                      ? i18nd("org.ro.plasmasetup", "Click Finish to start using your computer.")
                      : i18nd("org.ro.plasmasetup", "Click Finish, then sign in to your new account.")
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                opacity: 0.8
            }
        }
    }

    component SummaryCard: Rectangle {
        id: card
        property string title
        default property alias content: cardColumn.data

        implicitHeight: cardColumn.implicitHeight + 2 * Kirigami.Units.gridUnit
        radius: Kirigami.Units.cornerRadius * 3
        Kirigami.Theme.colorSet: Kirigami.Theme.View
        Kirigami.Theme.inherit: false
        color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.39)
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.10)

        ColumnLayout {
            id: cardColumn
            anchors.fill: parent
            anchors.margins: Kirigami.Units.gridUnit
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Heading {
                Layout.fillWidth: true
                Layout.bottomMargin: Kirigami.Units.smallSpacing
                level: 4
                text: card.title
            }
        }
    }
}
