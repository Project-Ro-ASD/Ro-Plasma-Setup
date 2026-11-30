// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Project Ro-ASD

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasmasetup.components as PlasmaSetupComponents

// Ro sayfa iskeleti: tema ve yerleşim bizde, içerik sayfanın sahibinde.
// "slot" alanı boş bırakılır; içerik sahibi kendi öğelerini buraya koyar.
PlasmaSetupComponents.SetupModule {
    id: root
    available: true
    nextEnabled: true

    contentItem: Item {
        id: page
        readonly property real referenceWidth: root.cardWidth > 0 ? root.cardWidth : Kirigami.Units.gridUnit * 30
        implicitWidth: referenceWidth

        // İçerik yuvası: yalnız prototipte görünen ince çerçeve (gerçek sayfada çizilmez)
        Rectangle {
            id: slot
            objectName: "ro-page-slot"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -parent.height * 0.06
            width: Math.min(parent.width, page.referenceWidth * 1.2)
            height: parent.height * 0.62
            radius: 18
            color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.03)
            border.width: 1
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.18)
        }
    }
}
