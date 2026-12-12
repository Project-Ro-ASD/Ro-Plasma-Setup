// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami
import org.ro.theme as RoTheme

// Bottom navigation footer replacing upstream stepFooter in Wizard.qml.
Item {
    id: root

    property bool onFinalPage: false
    property bool nextEnabled: true
    property bool dark: true
    property int currentIndex: 0
    property int stepCount: 0
    property bool reducedMotion: false
    property bool showDots: true

    signal backClicked()
    signal nextClicked()
    signal finishClicked()

    readonly property alias finishButton: finishBtn
    readonly property alias backButton: backBtn

    readonly property real edgeMargin: 2 * Kirigami.Units.gridUnit
    readonly property real dotSize: 6
    readonly property real currentDotWidth: 18
    readonly property real dotSpacing: 8

    implicitHeight: backBtn.implicitHeight + edgeMargin
    height: implicitHeight

    RoTheme.RoNavButton {
        id: backBtn

        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: root.edgeMargin
        anchors.bottomMargin: root.edgeMargin

        variant: 1
        primary: false
        dark: root.dark

        text: i18nc("@action:button", "Back")
        icon.name: "arrow-left-symbolic"

        onClicked: root.backClicked()

        Keys.onEnterPressed: clicked()
        Keys.onReturnPressed: clicked()
    }

    // Step indicator dots centered horizontally between the buttons
    Item {
        id: dotsContainer
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: root.edgeMargin
        }
        width: {
            if (root.stepCount <= 1) return 0
            return (root.stepCount - 1) * root.dotSize + root.currentDotWidth + (root.stepCount - 1) * root.dotSpacing
        }
        height: root.dotSize
        visible: root.showDots && root.stepCount > 1
        // Kabuk yeni metin eklemez (CONTRACT); noktalar yalnız görsel, ekran okuyucu atlar.
        Accessible.ignored: true

        Repeater {
            id: dotsRepeater
            model: root.stepCount

            Rectangle {
                id: dot
                width: index === root.currentIndex ? root.currentDotWidth : root.dotSize
                height: root.dotSize
                radius: root.dotSize / 2
                color: Kirigami.Theme.textColor
                opacity: index === root.currentIndex ? 1.0 : 0.38

                Behavior on width {
                    NumberAnimation {
                        duration: root.reducedMotion ? 0 : Kirigami.Units.longDuration
                        easing.type: Easing.OutCubic
                    }
                }

                // Position dots in a row centered in the container
                x: {
                    let xPos = 0
                    for (let i = 0; i < index; ++i) {
                        xPos += (i === root.currentIndex ? root.currentDotWidth : root.dotSize) + root.dotSpacing
                    }
                    return xPos
                }
            }
        }
    }

    RoTheme.RoNavButton {
        id: nextBtn

        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: root.edgeMargin
        anchors.bottomMargin: root.edgeMargin

        // RoNavButton places the arrow on the pointing side itself (no LayoutMirroring here)
        visible: !root.onFinalPage
        enabled: root.nextEnabled
        variant: 1
        primary: true
        dark: root.dark

        text: i18nc("@action:button", "Next")
        icon.name: "arrow-right-symbolic"

        onClicked: root.nextClicked()

        Keys.onEnterPressed: clicked()
        Keys.onReturnPressed: clicked()
    }

    RoTheme.RoNavButton {
        id: finishBtn

        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: root.edgeMargin
        anchors.bottomMargin: root.edgeMargin

        visible: root.onFinalPage
        enabled: root.nextEnabled
        variant: 1
        primary: true
        dark: root.dark

        text: i18nc("@action:button", "Finish")
        icon.name: "dialog-ok-symbolic"

        onClicked: root.finishClicked()

        Keys.onEnterPressed: clicked()
        Keys.onReturnPressed: clicked()
    }
}
