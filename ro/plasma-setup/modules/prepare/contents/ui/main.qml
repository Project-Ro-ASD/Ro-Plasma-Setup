// SPDX-FileCopyrightText: 2023 Devin Lin <devin@kde.org>
// SPDX-FileCopyrightText: 2025 Kristen McWilliam <kristen@kde.org>
//
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard
import org.kde.plasmasetup.prepareutil as Prepare
import org.kde.plasmasetup.components as PlasmaSetupComponents

PlasmaSetupComponents.SetupModule {
    id: root

    cardWidth: Math.min(Kirigami.Units.gridUnit * 30, root.contentItem.width - Kirigami.Units.gridUnit * 2)

    nextEnabled: true

    contentItem: ColumnLayout {

        ColumnLayout {
            Layout.maximumWidth: root.cardWidth
            Layout.alignment: Qt.AlignCenter
            spacing: Kirigami.Units.smallSpacing

            // TODO: Fix scaling support as seen here: https://invent.kde.org/plasma/plasma-setup/-/merge_requests/56

            // Label {
            // Layout.leftMargin: Kirigami.Units.gridUnit
            // Layout.rightMargin: Kirigami.Units.gridUnit
            // Layout.bottomMargin: Kirigami.Units.gridUnit
            // Layout.alignment: Qt.AlignTop
            // Layout.fillWidth: true

            // wrapMode: Text.Wrap
            // horizontalAlignment: Text.AlignHCenter
            // text: i18n("Adjust the size of elements on the screen.")
            // }

            // FormCard.FormCard {
            // id: scalingCard
            // maximumWidth: root.cardWidth

            // Layout.alignment: Qt.AlignTop | Qt.AlignHCenter

            // FormCard.FormComboBoxDelegate {
            // id: displayScaling
            // text: i18n("Display Scaling")
            // displayMode: FormCard.FormComboBoxDelegate.Dialog
            // model: Prepare.PrepareUtil.scalingOptions

            // Connections {
            // target: Prepare.PrepareUtil

            // function onScalingChanged(): void {
            // displayScaling.currentIndex = Prepare.PrepareUtil.scalingOptions.indexOf(Prepare.PrepareUtil.scaling.toString() + "%");
            // }
            // }

            // // remove % suffix
            // onCurrentValueChanged: Prepare.PrepareUtil.scaling = parseInt(currentValue.substring(0, currentValue.length - 1))
            // }
            // }

                // Ro: same box as the time page (a FormSwitchDelegate left no room for the
                // RoSetup switch, so its knob stuck out of the card)
                Rectangle {
                    id: darkThemeCard
                    Layout.preferredWidth: root.cardWidth
                    Layout.alignment: Qt.AlignTop | Qt.AlignHCenter
                    implicitHeight: darkThemeRow.implicitHeight + 2 * Kirigami.Units.largeSpacing
                    radius: Kirigami.Units.cornerRadius * 2
                    Kirigami.Theme.colorSet: Kirigami.Theme.View
                    Kirigami.Theme.inherit: false
                    color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.39)
                    border.width: 1
                    border.color: Qt.alpha(Kirigami.Theme.textColor, 0.12)

                    RowLayout {
                        id: darkThemeRow
                        anchors.fill: parent
                        anchors.leftMargin: Kirigami.Units.gridUnit
                        anchors.rightMargin: Kirigami.Units.gridUnit
                        spacing: Kirigami.Units.largeSpacing

                        Label {
                            Layout.fillWidth: true
                            text: i18n("Dark Theme")
                            wrapMode: Text.Wrap
                        }
                        Switch {
                            id: darkThemeSwitch
                            checked: Prepare.PrepareUtil.usingDarkTheme
                            Accessible.name: i18n("Dark Theme")
                            onToggled: {
                                if (checked !== Prepare.PrepareUtil.usingDarkTheme) {
                                    Prepare.PrepareUtil.usingDarkTheme = checked;
                                }
                            }
                        }
                    }
                }
        }
    }
}
