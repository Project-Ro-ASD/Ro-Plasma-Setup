// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import org.kde.kirigami as Kirigami
import org.ro.theme as RoTheme

// Bottom navigation footer replacing upstream stepFooter in Wizard.qml.
Item {
    id: root

    property bool onFinalPage: false
    property bool nextEnabled: true
    property bool dark: true

    signal backClicked()
    signal nextClicked()
    signal finishClicked()

    readonly property alias finishButton: finishBtn
    readonly property alias backButton: backBtn

    readonly property real edgeMargin: 2 * Kirigami.Units.gridUnit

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
