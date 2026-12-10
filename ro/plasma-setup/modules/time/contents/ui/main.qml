// SPDX-FileCopyrightText: 2023 Devin Lin <devin@kde.org>
// SPDX-FileCopyrightText: 2025 Kristen McWilliam <kristen@kde.org>
//
// SPDX-License-Identifier: GPL-2.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasmasetup.timeutil as Time
import org.kde.plasmasetup.languageutil as Language

import org.kde.plasmasetup.components as PlasmaSetupComponents
import org.ro.theme as RoTheme

// Ro: no world map. The zone is guessed (current setting, else the chosen language's
// country) and shown on a card; "Change…" opens a searchable list of cities.
PlasmaSetupComponents.SetupModule {
    id: root

    property string selectedZone: ""
    property bool showingList: false
    readonly property var zone: selectedZone ? Time.TimeUtil.zoneInfo(selectedZone) : ({})
    property string clock: ""
    property string date: ""

    function refreshClock(): void {
        clock = Time.TimeUtil.localTime(selectedZone);
        date = Time.TimeUtil.localDate(selectedZone);
    }

    function selectZone(id: string): void {
        selectedZone = id;
        if (Time.TimeUtil.currentTimeZone !== id) {
            Time.TimeUtil.currentTimeZone = id;
        }
        refreshClock();
    }

    function onPageActivated(): void {
        if (!selectedZone) {
            selectZone(Time.TimeUtil.guessTimeZone(Language.LanguageUtil.currentLanguage));
        }
        showingList = false;
    }

    function openList(): void {
        zoneList.times = {};
        searchField.text = "";
        zoneList.filter("");
        showingList = true;
        searchField.forceActiveFocus();
        Qt.callLater(zoneList.scrollToSelected);
    }

    contentItem: Item {
        id: page

        Timer {
            interval: 1000
            repeat: true
            running: page.visible && !root.showingList && root.selectedZone !== ""
            triggeredOnStart: true
            onTriggered: root.refreshClock()
        }

        // Summary: the guessed zone on a card
        ColumnLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.cardWidth
            spacing: Kirigami.Units.largeSpacing
            visible: !root.showingList

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: cardColumn.implicitHeight + 2 * Kirigami.Units.gridUnit
                radius: Kirigami.Units.cornerRadius * 2
                Kirigami.Theme.colorSet: Kirigami.Theme.View
                Kirigami.Theme.inherit: false
                color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.39) // Ro: like the lists
                border.width: 1
                border.color: Qt.alpha(Kirigami.Theme.textColor, 0.12)

                ColumnLayout {
                    id: cardColumn
                    anchors.centerIn: parent
                    width: parent.width - 2 * Kirigami.Units.gridUnit
                    spacing: Kirigami.Units.smallSpacing

                    Label {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: Kirigami.Units.gridUnit * 3
                        font.weight: Font.Light
                        text: root.clock
                    }

                    Kirigami.Heading {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        level: 2
                        wrapMode: Text.Wrap
                        text: root.zone.country ? root.zone.city + ", " + root.zone.country
                                                : (root.zone.city ?? root.selectedZone)
                    }

                    Label {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        opacity: 0.75
                        text: (root.zone.offsetText ?? "") + (root.date ? " · " + root.date : "")
                    }
                }
            }

            // Ro: glass pill like Back
            RoTheme.RoNavButton {
                Layout.alignment: Qt.AlignHCenter
                variant: 1
                dark: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Dark
                text: i18nd("plasma-setup-time", "Change…")
                icon.name: "document-edit-symbolic"
                onClicked: root.openList()
            }

            // Ro: same box as the clock card, so widths and edges line up
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.gridUnit
                implicitHeight: ntpRow.implicitHeight + 2 * Kirigami.Units.largeSpacing
                visible: Time.TimeUtil.canNtp
                radius: Kirigami.Units.cornerRadius * 2
                Kirigami.Theme.colorSet: Kirigami.Theme.View
                Kirigami.Theme.inherit: false
                color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.39)
                border.width: 1
                border.color: Qt.alpha(Kirigami.Theme.textColor, 0.12)

                RowLayout {
                    id: ntpRow
                    anchors.fill: parent
                    anchors.leftMargin: Kirigami.Units.gridUnit
                    anchors.rightMargin: Kirigami.Units.gridUnit
                    spacing: Kirigami.Units.largeSpacing

                    Label {
                        Layout.fillWidth: true
                        text: i18nd("plasma-setup-time", "Set time automatically from the internet")
                        wrapMode: Text.Wrap
                    }
                    Switch {
                        checked: Time.TimeUtil.ntp
                        onToggled: Time.TimeUtil.ntp = checked
                        Accessible.name: i18nd("plasma-setup-time", "Set time automatically from the internet")
                    }
                }
            }
        }

        // Change: searchable list of cities
        ColumnLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: root.cardWidth
            spacing: Kirigami.Units.smallSpacing
            visible: root.showingList

            Keys.onEscapePressed: root.showingList = false

            RowLayout {
                Layout.fillWidth: true

                // Ro: round glass button like Restart / Shut Down on the landing page
                RoTheme.RoNavButton {
                    variant: 1
                    dark: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Dark
                    icon.name: "go-previous-symbolic"
                    display: AbstractButton.IconOnly
                    leftPadding: 0
                    rightPadding: 0
                    implicitWidth: implicitHeight
                    // No text: RoNavButton draws any text next to the icon, and the round button has no room for it
                    Accessible.name: i18nd("plasma-setup-time", "Back")
                    ToolTip.visible: hovered
                    ToolTip.text: i18nd("plasma-setup-time", "Back")
                    onClicked: root.showingList = false
                }

                Kirigami.SearchField {
                    id: searchField
                    Layout.fillWidth: true
                    placeholderText: i18nd("plasma-setup-time", "Search city or country…")
                    onTextChanged: zoneList.filter(text)
                    Keys.onEscapePressed: root.showingList = false
                }
            }

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Component.onCompleted: {
                    if (background) {
                        background.visible = true;
                        background.opacity = 0.39; // Ro: the dawn scene shows through the list
                    }
                }

                ListView {
                    id: zoneList
                    clip: true
                    currentIndex: -1
                    model: []

                    // Local times are computed once per opening, not per frame
                    property var times: ({})

                    function filter(text: string): void {
                        const all = Time.TimeUtil.zones();
                        if (Object.keys(times).length === 0) {
                            const t = {};
                            for (const z of all) {
                                t[z.id] = Time.TimeUtil.localTime(z.id);
                            }
                            times = t;
                        }
                        const needle = text.trim().toLowerCase();
                        model = needle === "" ? all : all.filter(z =>
                            z.city.toLowerCase().includes(needle)
                            || z.country.toLowerCase().includes(needle)
                            || z.id.toLowerCase().includes(needle));
                    }

                    function scrollToSelected(): void {
                        for (let i = 0; i < model.length; i++) {
                            if (model[i].id === root.selectedZone) {
                                positionViewAtIndex(i, ListView.Center);
                                return;
                            }
                        }
                    }

                    delegate: RadioDelegate {
                        id: row
                        required property var modelData

                        width: ListView.view.width
                        text: modelData.country ? modelData.city + ", " + modelData.country : modelData.city
                        checked: modelData.id === root.selectedZone

                        contentItem: RowLayout {
                            spacing: Kirigami.Units.largeSpacing

                            Label {
                                Layout.fillWidth: true
                                Layout.leftMargin: row.indicator ? row.indicator.width + row.spacing : 0
                                text: row.text
                                elide: Text.ElideRight
                            }
                            Label {
                                opacity: 0.7
                                text: row.modelData.offsetText + "  " + (zoneList.times[row.modelData.id] ?? "")
                            }
                        }

                        onClicked: {
                            root.selectZone(modelData.id);
                            root.showingList = false;
                        }
                    }
                }
            }
        }
    }
}
