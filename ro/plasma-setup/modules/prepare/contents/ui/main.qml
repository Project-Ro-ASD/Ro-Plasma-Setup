// SPDX-FileCopyrightText: 2023 Devin Lin <devin@kde.org>
// SPDX-FileCopyrightText: 2025 Kristen McWilliam <kristen@kde.org>
// SPDX-FileCopyrightText: Project Ro-ASD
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

                // Ro: koyu/açık önizleme kartları ve vurgu rengi, saat sayfasıyla aynı kutuda
                Rectangle {
                    id: appearanceCard
                    Layout.preferredWidth: root.cardWidth
                    Layout.alignment: Qt.AlignTop | Qt.AlignHCenter
                    implicitHeight: appearanceColumn.implicitHeight + 2 * Kirigami.Units.largeSpacing
                    radius: Kirigami.Units.cornerRadius * 2
                    Kirigami.Theme.colorSet: Kirigami.Theme.View
                    Kirigami.Theme.inherit: false
                    color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.39)
                    border.width: 1
                    border.color: Qt.alpha(Kirigami.Theme.textColor, 0.12)

                    ColumnLayout {
                        id: appearanceColumn
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.largeSpacing
                        spacing: Kirigami.Units.largeSpacing

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.largeSpacing

                            ThemeCard {
                                dark: true
                                text: i18nc("@option:radio color scheme", "Dark")
                            }
                            ThemeCard {
                                dark: false
                                text: i18nc("@option:radio color scheme", "Light")
                            }
                        }

                        Kirigami.Separator {
                            Layout.fillWidth: true
                        }

                        Label {
                            Layout.fillWidth: true
                            text: i18nc("@label", "Accent color:")
                            wrapMode: Text.Wrap
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: Kirigami.Units.smallSpacing

                            Repeater {
                                // Veri: ilk öğe şemanın kendi vurgusu (Ro mavisi; AccentColor silinir), diğerleri KDE'nin
                                // Renkler sayfasındaki vurgu renkleri (plasma-workspace kcms/colors/ui/AccentColorUI.qml)
                                model: root.accentChoices
                                delegate: AccentButton {
                                    required property var modelData
                                    accent: modelData.color
                                    Accessible.name: modelData.name
                                    ToolTip.text: modelData.name
                                    ToolTip.visible: hovered
                                    ToolTip.delay: Kirigami.Units.toolTipDelay
                                }
                            }
                        }

                        Label {
                            Layout.fillWidth: true
                            text: i18nc("@label", "Secondary color:")
                            wrapMode: Text.Wrap
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: Kirigami.Units.smallSpacing

                            // Ara renk (kdeglobals [Ro] SecondaryColor): vurguya uyar, kapalı, ya da vurgu renklerinin
                            // biriyle sabit; daireler o rengin gri yüzeyle uyumlu (sönük) hâlini gösterir
                            SecondaryButton {
                                value: "accent"
                                swatch: root.harmonious(Kirigami.Theme.highlightColor)
                                Accessible.name: i18nc("@option:radio secondary color", "Follow the accent color")
                                ToolTip.text: Accessible.name
                                ToolTip.visible: hovered
                                ToolTip.delay: Kirigami.Units.toolTipDelay
                            }
                            SecondaryButton {
                                value: "off"
                                swatch: root.neutralSwatch
                                Accessible.name: i18nc("@option:radio secondary color", "Off")
                                ToolTip.text: Accessible.name
                                ToolTip.visible: hovered
                                ToolTip.delay: Kirigami.Units.toolTipDelay
                            }
                            Repeater {
                                model: root.accentChoices.filter(choice => choice.color !== "#686b6f")
                                delegate: SecondaryButton {
                                    required property var modelData
                                    readonly property color target: modelData.color === "" ? root.roBlue : modelData.color
                                    value: Math.round(target.r * 255) + "," + Math.round(target.g * 255) + "," + Math.round(target.b * 255)
                                    swatch: root.harmonious(target)
                                    Accessible.name: modelData.name
                                    ToolTip.text: modelData.name
                                    ToolTip.visible: hovered
                                    ToolTip.delay: Kirigami.Units.toolTipDelay
                                }
                            }
                        }

                        Kirigami.Separator {
                            Layout.fillWidth: true
                        }

                        // Ro: ekran ölçekleme; değişiklik 10 sn içinde onaylanmazsa geri alınır
                        Label {
                            Layout.fillWidth: true
                            text: i18n("Display Scaling")
                            wrapMode: Text.Wrap
                        }

                        // Düğmeler satırı eşit paylaşır; kart dar olsa da taşmaz.
                        // Geri sayım sırasında yerini onay satırı alır, kartın boyu değişmez.
                        RowLayout {
                            id: scaleButtons
                            Layout.fillWidth: true
                            visible: scaleConfirm.secondsLeft === 0
                            spacing: Kirigami.Units.smallSpacing

                            Repeater {
                                model: [100, 125, 150, 175, 200]
                                delegate: Button {
                                    required property int modelData
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    Layout.minimumWidth: 0
                                    text: i18nc("@option:radio scale percentage", "%1%", modelData)
                                    checkable: true
                                    checked: Prepare.PrepareUtil.scaling === modelData
                                    enabled: scaleConfirm.secondsLeft === 0
                                    onClicked: scaleConfirm.apply(modelData)
                                }
                            }
                        }

                        RowLayout {
                            id: scaleConfirm
                            property int previous: 100
                            property int secondsLeft: 0

                            function apply(value) {
                                if (value === Prepare.PrepareUtil.scaling) {
                                    return;
                                }
                                previous = Prepare.PrepareUtil.scaling;
                                Prepare.PrepareUtil.scaling = value;
                                secondsLeft = 10;
                                countdown.restart();
                            }
                            function finish(keep) {
                                countdown.stop();
                                secondsLeft = 0;
                                if (!keep) {
                                    Prepare.PrepareUtil.scaling = previous;
                                }
                            }

                            Layout.fillWidth: true
                            Layout.preferredHeight: scaleButtons.implicitHeight
                            visible: secondsLeft > 0
                            spacing: Kirigami.Units.smallSpacing

                            Timer {
                                id: countdown
                                interval: 1000
                                repeat: true
                                onTriggered: {
                                    scaleConfirm.secondsLeft -= 1;
                                    if (scaleConfirm.secondsLeft <= 0) {
                                        scaleConfirm.finish(false);
                                    }
                                }
                            }

                            Label {
                                Layout.fillWidth: true
                                text: i18ncp("@info", "Keep this scale? Reverting in %1 second.", "Keep this scale? Reverting in %1 seconds.", scaleConfirm.secondsLeft)
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                font: Kirigami.Theme.smallFont
                                color: Kirigami.Theme.neutralTextColor
                            }
                            Button {
                                text: i18nc("@action:button", "Keep")
                                onClicked: scaleConfirm.finish(true)
                            }
                            Button {
                                text: i18nc("@action:button", "Revert")
                                onClicked: scaleConfirm.finish(false)
                            }
                        }
                    }
                }
        }
    }

    // Ro: seçilebilir tema önizlemesi; seçili kartın çerçevesi vurgu renginde, boyu değişmez
    component ThemeCard: AbstractButton {
        id: themeCard
        required property bool dark
        readonly property bool selected: Prepare.PrepareUtil.usingDarkTheme === dark

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.minimumWidth: 0
        implicitWidth: 0
        checkable: true
        checked: selected
        autoExclusive: false
        Accessible.role: Accessible.RadioButton
        Accessible.name: text
        onClicked: {
            if (!selected) {
                Prepare.PrepareUtil.usingDarkTheme = dark;
            }
        }

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: width * 9 / 16
                radius: Kirigami.Units.cornerRadius
                color: Qt.alpha(Kirigami.Theme.textColor, 0.08)
                border.width: themeCard.selected ? 2 : 1
                border.color: themeCard.selected || themeCard.visualFocus
                    ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, 0.12)

                Image {
                    anchors.fill: parent
                    anchors.margins: parent.border.width
                    source: "file:///usr/share/plasma/look-and-feel/" + (themeCard.dark ? "org.ro.dark" : "org.ro.light")
                        + "/contents/previews/preview.png"
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Kirigami.Units.smallSpacing

                Kirigami.Icon {
                    implicitWidth: Kirigami.Units.iconSizes.small
                    implicitHeight: Kirigami.Units.iconSizes.small
                    source: "checkmark-symbolic"
                    color: Kirigami.Theme.highlightColor
                    // Yer her zaman ayrılır; seçim değişince yazı kaymaz
                    opacity: themeCard.selected ? 1 : 0
                }
                Label {
                    text: themeCard.text
                }
            }
        }
    }

    // Ro: vurgu rengi dairesi; boş renk şemanın kendi vurgusu demek
    // Ro: vurgu seçenekleri; "" = şemanın kendi vurgusu (Ro mavisi)
    readonly property var accentChoices: [
        { color: "", name: i18nc("@option:radio accent color", "Default") },
        { color: "#e93a9a", name: i18nc("@option:radio accent color", "Pink") },
        { color: "#e93d58", name: i18nc("@option:radio accent color", "Red") },
        { color: "#e9643a", name: i18nc("@option:radio accent color", "Orange") },
        { color: "#e8cb2d", name: i18nc("@option:radio accent color", "Yellow") },
        { color: "#3dd425", name: i18nc("@option:radio accent color", "Green") },
        { color: "#00d3b8", name: i18nc("@option:radio accent color", "Teal") },
        { color: "#3daee9", name: i18nc("@option:radio accent color", "Blue") },
        { color: "#b875dc", name: i18nc("@option:radio accent color", "Lilac") },
        { color: "#926ee4", name: i18nc("@option:radio accent color", "Purple") },
        { color: "#686b6f", name: i18nc("@option:radio accent color", "Gray") }
    ]
    // Renk daireleri: en uzun satır (ara renk, 13 daire) kartın içine sığsın; iki satır aynı boyda
    readonly property real colorCircleSize: Math.min(Kirigami.Units.iconSizes.medium,
        Math.floor((root.cardWidth - 2 * Kirigami.Units.largeSpacing - 12 * Kirigami.Units.smallSpacing) / 13))
    // Ro renk şemalarının kendi vurgusu (RoDark / RoLight Colors:Selection)
    readonly property color roBlue: Prepare.PrepareUtil.usingDarkTheme ? "#7da2e8" : "#3059a6"
    readonly property color neutralSwatch: Prepare.PrepareUtil.usingDarkTheme ? "#4a4d52" : "#c6c8cc"
    // Ara renk dairesi: nötr griyle rengin karışımı, kartlarda görünecek tonun daha belirgin hâli
    function harmonious(color) {
        const c = Qt.lighter(color, 1.0)
        const n = root.neutralSwatch
        return Qt.rgba(n.r + (c.r - n.r) * 0.45, n.g + (c.g - n.g) * 0.45, n.b + (c.b - n.b) * 0.45, 1)
    }

    component SecondaryButton: AbstractButton {
        id: secondaryButton
        required property string value
        required property color swatch
        readonly property bool selected: Prepare.PrepareUtil.secondaryColor === value

        implicitWidth: root.colorCircleSize
        implicitHeight: root.colorCircleSize
        Accessible.role: Accessible.RadioButton
        Accessible.checked: selected
        onClicked: Prepare.PrepareUtil.setSecondaryColor(value)

        background: Rectangle {
            radius: width / 2
            color: secondaryButton.swatch
            border.width: secondaryButton.selected || secondaryButton.visualFocus ? 2 : 0
            border.color: Kirigami.Theme.textColor

            // "Kapalı": çapraz çizgi
            Rectangle {
                visible: secondaryButton.value === "off"
                anchors.centerIn: parent
                width: parent.width * 0.7
                height: 2
                rotation: -45
                color: Kirigami.Theme.textColor
                opacity: 0.6
            }
        }
        contentItem: Kirigami.Icon {
            // "Vurguya uyar": bağlantı simgesi; seçiliyse onay işareti
            source: secondaryButton.selected ? "checkmark-symbolic" : "link"
            color: "white"
            visible: secondaryButton.selected || secondaryButton.value === "accent"
            implicitWidth: Kirigami.Units.iconSizes.small
            implicitHeight: Kirigami.Units.iconSizes.small
        }
    }

    component AccentButton: AbstractButton {
        id: accentButton
        required property string accent
        readonly property bool selected: Prepare.PrepareUtil.accentColor === accent

        implicitWidth: root.colorCircleSize
        implicitHeight: root.colorCircleSize
        Accessible.role: Accessible.RadioButton
        Accessible.checked: selected
        onClicked: Prepare.PrepareUtil.setAccentColor(accent)

        background: Rectangle {
            radius: width / 2
            // Varsayılan daire şemanın kendi vurgusunu (Ro mavisi) gösterir; o anki vurgu başka olabilir
            color: accentButton.accent === "" ? root.roBlue : accentButton.accent
            border.width: accentButton.selected || accentButton.visualFocus ? 2 : 0
            border.color: Kirigami.Theme.textColor
        }
        contentItem: Kirigami.Icon {
            source: "checkmark-symbolic"
            color: "white"
            visible: accentButton.selected
            implicitWidth: Kirigami.Units.iconSizes.small
            implicitHeight: Kirigami.Units.iconSizes.small
        }
    }
}
