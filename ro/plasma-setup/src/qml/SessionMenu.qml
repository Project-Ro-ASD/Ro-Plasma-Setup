/*
    SPDX-FileCopyrightText: 2026 Kristen McWilliam <kristen@kde.org>

    SPDX-License-Identifier: LGPL-2.1-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import org.kde.plasma.private.kicker as Kicker
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels

/*!
    Provides system session actions such as restart and shutdown.

    A widget that displays buttons for system session actions like restart and shutdown. Intended to
    be placed in the landing page / outside of the wizard steps to allow users to easily manage the session.
*/
Flow {
    id: root

    spacing: 12 // Ro: same gap as the corner buttons
    flow: Flow.LeftToRight

    // Ro: glass colours follow the dawn scene (dark: night sky, light: day sky)
    readonly property color backgroundColor: Kirigami.Theme.backgroundColor
    readonly property bool dark: (0.2126 * backgroundColor.r + 0.7152 * backgroundColor.g
                                  + 0.0722 * backgroundColor.b) < 0.5

    Kicker.SystemModel {
        id: systemModel
    }

    KItemModels.KSortFilterProxyModel {
        id: filteredModel
        sourceModel: systemModel

        // Whitelist only restart + shutdown actions.
        // Note: Some setups use "reboot" instead of "restart", so accept both.
        readonly property var allowedActionIds: ({
            "restart": true,
            "reboot": true,
            "shutdown": true
        })

        filterRowCallback: (sourceRow, sourceParent) => {
            const FavoriteIdRole = sourceModel.KItemModels.KRoleNames.role("favoriteId");
            const favoriteId = String(sourceModel.data(sourceModel.index(sourceRow, 0, sourceParent), FavoriteIdRole));
            return allowedActionIds[favoriteId] === true;
        }

        /*!
            Triggers the action associated with the given proxy row.

            @param proxyRow The row index in the proxy model to trigger, e.g. reboot or shutdown.
        */
        function trigger(proxyRow: int): void {
            const sourceIndex = mapToSource(index(proxyRow, 0));
            systemModel.trigger(sourceIndex.row, "", null);
        }
    }

    Repeater {
        model: filteredModel

        // Ro: round glass icon buttons like the corner navigation (PSU-09 C); the name is a tooltip
        delegate: AbstractButton {
            id: sessionButton
            required property int index
            required property var model

            text: model.display
            icon.name: model.decoration

            implicitWidth: 44
            implicitHeight: 44
            hoverEnabled: true
            Accessible.name: text
            ToolTip.visible: hovered
            ToolTip.delay: Kirigami.Units.toolTipDelay
            ToolTip.text: text

            scale: pressed ? 0.97 : (hovered ? 1.03 : 1.0)
            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            background: Rectangle {
                radius: height / 2
                color: root.dark ? Qt.rgba(1, 1, 1, 0.10 + (sessionButton.hovered ? 0.08 : 0))
                                 : Qt.rgba(1, 1, 1, 0.62 + (sessionButton.hovered ? 0.12 : 0))
                border.width: sessionButton.visualFocus ? 2 : 1
                border.color: sessionButton.visualFocus ? Kirigami.Theme.highlightColor
                            : (root.dark ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(1, 1, 1, 0.85))
            }

            contentItem: Item {
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: Kirigami.Units.iconSizes.small
                    height: width
                    source: sessionButton.icon.name
                    color: root.dark ? "#FFFFFF" : "#0F1A33"
                    isMask: true
                }
            }

            onClicked: filteredModel.trigger(index)

            Keys.onEnterPressed: clicked()
            Keys.onReturnPressed: clicked()
        }
    }
}
