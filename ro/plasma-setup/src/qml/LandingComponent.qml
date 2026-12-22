// SPDX-FileCopyrightText: 2023 Devin Lin <devin@kde.org>
// SPDX-FileCopyrightText: 2026 Tiziano Gaia <ti.gaia@proton.me>
//
// SPDX-License-Identifier: GPL-2.0-or-later


import QtCore
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasmasetup.prepareutil as Prepare
import org.kde.plasmasetup
import org.ro.theme as RoTheme

Item {
    id: root

    readonly property real scaleStart: 1.4
    readonly property real scaleLanding: 1.2
    readonly property real scaleSteps: 1

    property bool landingActive: true

    // Ro: accessibility switches (owned by Wizard.qml, shown in the landing menu)
    property bool reducedMotion: false
    property bool largeText: false
    property bool screenReader: false

    readonly property real roFontScale: largeText ? 1.25 : 1.0

    signal requestNextPage()
    signal reducedMotionToggled(bool enabled)
    signal largeTextToggled(bool enabled)
    signal screenReaderToggled(bool enabled)

    function activateLanding(): void {
        backgroundImage.scale = scaleLanding;
        contentOpacityAnim.to = 1;
        contentOpacityAnim.restart();

        button.forceActiveFocus(Qt.TabFocusReason);
    }

    property real contentOpacity: 0
    NumberAnimation on contentOpacity {
        id: contentOpacityAnim
        running: true
        duration: root.reducedMotion ? 0 : 1000
        to: 1

        // shorten animation after initial run
        onFinished: duration = root.reducedMotion ? 0 : 200
    }

    Image {
        id: backgroundImage
        anchors.fill: parent
        visible: false // Ro: the shared RoBackdrop shows through

        readonly property bool isLandscape: width >= height

        source: {
            const landscapeFile = "5120x2880.png";
            const portraitFile  = "1440x2960.png";

            const lightFolder = "wallpapers/Next/contents/images/";
            const darkFolder  = "wallpapers/Next/contents/images_dark/";
            const themedFolder = Prepare.PrepareUtil.usingDarkTheme ? darkFolder : lightFolder;

            function locate(file) {
                return StandardPaths.locate(StandardPaths.GenericDataLocation, themedFolder + file)
                    || StandardPaths.locate(StandardPaths.GenericDataLocation, lightFolder + file);
            }

            const primary = isLandscape ? landscapeFile : portraitFile;
            const secondary = isLandscape ? portraitFile : landscapeFile;

            return locate(primary) || locate(secondary) || "";
        }
        fillMode: Image.PreserveAspectCrop

        opacity: 0

        NumberAnimation on opacity {
            running: true
            duration: root.reducedMotion ? 0 : 400
            to: 1
            easing.type: Easing.InOutQuad
        }

        // zoom animation
        scale: scaleStart
        Component.onCompleted: scale = scaleLanding

        Behavior on scale {
            NumberAnimation {
                duration: root.reducedMotion ? 0 : 2000
                easing.type: Easing.OutExpo
            }
        }

        // darken image slightly
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.3)
        }
    }

    // split layout decisions into narrow vs short:
    // - isNarrow controls layout mode (desktop vs compact bottom bar)
    // - isShort only enables scrolling / tighter spacing, & keeps desktop layout if width is fine
    readonly property bool isNarrow: width < Kirigami.Units.gridUnit * 34
    readonly property bool isShort:  height < Kirigami.Units.gridUnit * 22
    readonly property bool isTight:  isNarrow || isShort

    ColumnLayout {
        anchors.fill: parent

        anchors.leftMargin:  root.isTight ? Kirigami.Units.gridUnit * 2 : Kirigami.Units.gridUnit * 4
        anchors.rightMargin: root.isTight ? Kirigami.Units.gridUnit * 2 : Kirigami.Units.gridUnit * 4
        anchors.bottomMargin: Kirigami.Units.gridUnit * 2
        spacing: Kirigami.Units.largeSpacing

        // spacers expand only on roomy screens to keep center content centered
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: !root.isTight
            Layout.preferredHeight: root.isTight ? Kirigami.Units.largeSpacing : 0
        }

        ColumnLayout {
            id: centerBlock

            enabled: root.landingActive

            opacity: root.contentOpacity

            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            spacing: Kirigami.Units.largeSpacing

            Label {
                Layout.fillWidth: true
                // Ro: upstream's string, translated in every language, with the product name replaced
                text: (Kirigami.Settings.isMobile
                    ? i18n("Welcome to<br/><b>Plasma Mobile</b>")
                    : i18n("Welcome to<br/><b>Plasma Desktop</b>")).replace(/<b>.*<\/b>/, "<b>Ro-ASD</b>")

                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap

                font.pointSize: Math.round(18 * root.roFontScale)
                color: Kirigami.Theme.textColor // Ro: readable on the light and dark dawn scene
            }

            // Ro: accent pill, the same button as Next (PSU-09 C)
            RoTheme.RoNavButton {
                id: button
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Kirigami.Units.smallSpacing

                variant: 1
                primary: true
                dark: sessionMenu.dark

                opacity: root.contentOpacity
                text: i18n("Begin Setup")
                icon.name: "arrow-right-symbolic"

                onClicked: {
                    backgroundImage.scale = scaleSteps;
                    contentOpacityAnim.to = 0;
                    contentOpacityAnim.restart();
                    root.requestNextPage()
                }

                Keys.onEnterPressed: clicked()
                Keys.onReturnPressed: clicked()
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: !root.isTight
            Layout.preferredHeight: root.isTight ? Kirigami.Units.largeSpacing : 0
        }

        // only switch to compact bottom bar when narrow, not merely short
        Item {
            id: bottomBar

            Layout.fillWidth: true
            Layout.alignment: Qt.AlignBottom
            Layout.preferredHeight: root.isNarrow
                ? poweredBy.implicitHeight + Kirigami.Units.smallSpacing + cornerButtons.implicitHeight
                : Math.max(poweredBy.implicitHeight, cornerButtons.implicitHeight)

            Kirigami.Heading {
                id: poweredBy

                opacity: root.contentOpacity
                width: parent.width
                y: root.isNarrow ? 0 : (parent.height - height) / 2

                text: i18nc("%1 is the distro name", "Powered by<br/><b>%1</b>", InitialStartUtil.distroName)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap

                level: 5
                color: Kirigami.Theme.textColor // Ro: readable on the light and dark dawn scene
            }

            Row {
                id: cornerButtons
                spacing: 12 // Ro: same gap as the corner buttons

                // Ro: fades with the landing text; otherwise it stays under the corner Next button
                opacity: root.contentOpacity
                visible: opacity > 0
                enabled: root.landingActive
                x: root.isNarrow ? (parent.width - width) / 2 : parent.width - width
                y: root.isNarrow ? poweredBy.height + Kirigami.Units.smallSpacing : (parent.height - height) / 2

                // Ro: accessibility button next to the session buttons; the popup opens above it
                RoAccessibilityMenu {
                    id: accessibilityMenu

                    reducedMotion: root.reducedMotion
                    largeText: root.largeText
                    screenReader: root.screenReader

                    onReducedMotionToggled: (enabled) => root.reducedMotionToggled(enabled)
                    onLargeTextToggled: (enabled) => root.largeTextToggled(enabled)
                    onScreenReaderToggled: (enabled) => root.screenReaderToggled(enabled)
                }

                SessionMenu {
                    id: sessionMenu
                }
            }
        }
    }
}
