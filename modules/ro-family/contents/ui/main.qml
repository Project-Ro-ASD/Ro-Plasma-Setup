// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Project Ro-ASD

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasmasetup.components as PlasmaSetupComponents

// Ro page skeleton: theme and layout are owned here; page content belongs to its owner.
// The slot item is left empty for the content owner to populate.
PlasmaSetupComponents.SetupModule {
    id: root
    available: true
    nextEnabled: true

    contentItem: Item {
        id: page
        readonly property real referenceWidth: root.cardWidth > 0 ? root.cardWidth : Kirigami.Units.gridUnit * 30
        implicitWidth: referenceWidth

        // Empty content slot; filled by the page content owner.
        Item {
            id: slot
            objectName: "ro-page-slot"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -parent.height * 0.06
            width: Math.min(parent.width, page.referenceWidth * 1.2)
            height: parent.height * 0.62
        }
    }
}
