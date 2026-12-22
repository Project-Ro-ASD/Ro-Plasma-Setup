/*
SPDX-FileCopyrightText: 2024 Evgeny Chesnokov <echesnokov@astralinux.ru>
SPDX-FileCopyrightText: 2025 Kristen McWilliam <kristen@kde.org>

SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels

import org.kde.plasmasetup
import org.kde.plasmasetup.components as PlasmaSetupComponents

import org.kde.plasma.private.kcm_keyboard as KCMKeyboard

PlasmaSetupComponents.SetupModule {
    id: root

    available: !Kirigami.Settings.isMobile

    function onPageActivated(): void {
        // Temporarily disable the highlight move duration so the correct
        // layout is preselected when the page is activated.
        layoutsView.highlightMoveDuration = 0;
        variantView.highlightMoveDuration = 0;
        // Ro: a fresh system gets the layout of the installer's language
        KeyboardUtil.suggestLayout();
        // Set the initial current item to the system's current layout.
        layoutsView.currentIndex = layoutsProxy.findCurrentLayoutIndex();
        // Set the initial current variant to the system's current variant.
        root.rebuildVariants();
        variantView.currentIndex = variantProxy.findCurrentVariantIndex();
        // Reset the highlight move duration to the default value.
        layoutsView.highlightMoveDuration = -1;
        variantView.highlightMoveDuration = -1;
        searchField.forceActiveFocus();
    }

    KCMKeyboard.LayoutSearchModel {
        id: layoutSearchProxy
        sourceModel: KCMKeyboard.LayoutModel {}
        searchString: ""
    }

    KItemModels.KSortFilterProxyModel {
        id: layoutsProxy
        sourceModel: layoutSearchProxy
        sortRoleName: "searchScore"
        sortOrder: Qt.AscendingOrder

        filterRowCallback: function (row, parent) {
            const modelIndex = sourceModel.index(row, 0, parent);
            const currentVariantName = modelIndex.data(KItemModels.KRoleNames.role("variantName"));
            const description = modelIndex.data(KItemModels.KRoleNames.role("description"));

            if (currentVariantName !== '') {
                return false;
            }

            if (searchField.text.length > 0) {
                const score = modelIndex.data(KItemModels.KRoleNames.role("searchScore"));
                if (score !== 0) {
                    return true;
                }
                const shortNameRole = KItemModels.KRoleNames.role("shortName");
                const currentName = modelIndex.data(shortNameRole);
                const searchScoreRole = KItemModels.KRoleNames.role("searchScore");
                for (let i = 0; i < sourceModel.rowCount(); i++) {
                    const index = sourceModel.index(i, 0, parent);
                    const name = sourceModel.data(index, shortNameRole);
                    const variantSearchScore = sourceModel.data(index, searchScoreRole);
                    if (name === currentName && variantSearchScore > 100) {
                        return true;
                    }
                }
                return false;
            }

            return true;
        }

        // Returns the index matching the system's current keyboard layout, or -1 if not found.
        function findCurrentLayoutIndex(): int {
            // If there are multiple layouts configured (e.g. "us,ru") we only want to consider the
            // second one for layout selection — in such a case the first one should be `us` to
            // pair with a non-latin layout.
            const layoutName = KeyboardUtil.layoutName.split(",").pop().trim();

            // Iterate through the rows to find the layout that matches the system's current layout.
            for (let i = 0; i < rowCount(); i++) {
                const proxyIndex = index(i, 0);
                const shortName = data(proxyIndex, KItemModels.KRoleNames.role("shortName"));
                const description = data(proxyIndex, KItemModels.KRoleNames.role("description"));

                if (shortName === layoutName) {
                    console.warn("Found keyboard layout matching system default:", shortName, description);
                    return i;
                }
            }

            console.warn("No keyboard layout matching system default found for layout name:", layoutName);
            return -1; // Not found
        }
    }

    KItemModels.KSortFilterProxyModel {
        id: variantProxy
        sourceModel: layoutSearchProxy
        sortRoleName: "searchScore"
        sortOrder: Qt.AscendingOrder

        filterRowCallback: function (row, parent) {
            if (!layoutsView.currentItem) {
                return false;
            }

            const modelIndex = sourceModel.index(row, 0, parent);
            const currentName = modelIndex.data(KItemModels.KRoleNames.role("shortName"));
            const selectedName = layoutsView.currentItem.shortName;

            if (currentName !== selectedName) {
                return false;
            }

            if (searchField.text.length > 0) {
                const searchScore = modelIndex.data(KItemModels.KRoleNames.role("searchScore"));
                return searchScore > 100;
            }

            return true;
        }

        // Ro: the filtered rows as plain objects (KRoleNames only works attached to the model)
        function rows(): var {
            const result = [];
            for (let i = 0; i < rowCount(); i++) {
                const proxyIndex = index(i, 0);
                result.push({
                    shortName: data(proxyIndex, KItemModels.KRoleNames.role("shortName")),
                    description: data(proxyIndex, KItemModels.KRoleNames.role("description")),
                    variantName: data(proxyIndex, KItemModels.KRoleNames.role("variantName")),
                    order: i
                });
            }
            return result;
        }

        // Returns the index matching the system's current keyboard layout variant, or -1 if not found.
        function findCurrentVariantIndex(): int {
            const layoutIndex = layoutsView.currentIndex;
            if (layoutIndex === -1) {
                return -1; // No layout selected, so no variant to find
            }

            const layoutModelIndex = layoutsProxy.index(layoutIndex, 0);
            const layoutShortName = layoutsProxy.data(layoutModelIndex, KItemModels.KRoleNames.role("shortName"));

            // The system's current layout variant, if any (e.g. "dvorak" in "us(dvorak)").
            //
            // If there are multiple variants configured (e.g. a layout of "us,ru(bak)") we only
            // want to consider the second one for variant selection — in such a case the first one
            // should be a blank variant for the latin fallback layout, while the second one is for
            // the actual non-latin layout we care about showing in the picker.
            const currentVariantName = KeyboardUtil.layoutVariant.split(",").pop().trim();

            // Iterate through the rows to find the variant that matches the system's current variant for the selected layout.
            // Ro: the view shows variantOrdered, so the index is looked up there
            for (let i = 0; i < root.variantRows.length; i++) {
                const shortName = root.variantRows[i].shortName;
                const variantName = root.variantRows[i].variantName;

                if (shortName === layoutShortName && variantName === currentVariantName) {
                    console.warn("Found keyboard variant matching system default. Layout:", shortName, "Variant:", variantName);
                    return i;
                }
            }

            console.warn("No keyboard variant matching system default found for layout:", layoutShortName, "and variant name:", currentVariantName);
            return -1; // Not found
        }
    }

    // Ro: variants in a fixed order instead of the search score: the plain layout first (Turkish Q),
    // then F, then the other variants of the same language, other languages after them, Kurdish last
    // A plain array: a ListModel filled after the view exists leaves its roles unknown to the delegates
    property var variantRows: []

    function variantRank(variantName: string, description: string, baseDescription: string): int {
        if (variantName === "") {
            return 0;
        }
        if (variantName === "f") {
            return 1;
        }
        if (variantName.startsWith("ku") || description.startsWith("Kurdish")) {
            return 9;
        }
        if (baseDescription.length > 0 && description.startsWith(baseDescription)) {
            return 2;
        }
        return 5;
    }

    function rebuildVariants(): void {
        const rows = variantProxy.rows();
        let baseDescription = "";
        for (const row of rows) {
            if (row.variantName === "") {
                baseDescription = row.description;
            }
        }
        // Searching may hide the plain layout; its name is then taken from the layout list
        if (baseDescription === "" && layoutsView.currentItem) {
            baseDescription = layoutsView.currentItem.description;
        }
        rows.sort((a, b) => (root.variantRank(a.variantName, a.description, baseDescription)
                - root.variantRank(b.variantName, b.description, baseDescription)) || a.order - b.order);
        const current = variantView.currentItem ? variantView.currentItem.variantName : null;
        root.variantRows = rows;
        if (current !== null) {
            variantView.currentIndex = rows.findIndex(row => row.variantName === current);
        }
    }

    Connections {
        target: variantProxy
        function onModelReset() { Qt.callLater(root.rebuildVariants); }
        function onRowsInserted() { Qt.callLater(root.rebuildVariants); }
        function onRowsRemoved() { Qt.callLater(root.rebuildVariants); }
        function onLayoutChanged() { Qt.callLater(root.rebuildVariants); }
    }

    contentItem: ColumnLayout {
        id: mainColumn

        ColumnLayout {
            Layout.alignment: Qt.AlignCenter
            spacing: Kirigami.Units.smallSpacing

            Label {
                id: titleLabel
                Layout.leftMargin: Kirigami.Units.gridUnit
                Layout.rightMargin: Kirigami.Units.gridUnit
                Layout.bottomMargin: Kirigami.Units.gridUnit
                Layout.alignment: Qt.AlignTop
                Layout.fillWidth: true

                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                text: i18n("Select your keyboard layout and language.")
            }

            Kirigami.SearchField {
                id: searchField
                Layout.fillWidth: true
                onAccepted: {
                    layoutSearchProxy.searchString = searchField.text.trim();
                }
            }

            RowLayout {
                Layout.fillWidth: true
                // Ro: fills the page; the lists' own length must not make the page taller
                Layout.fillHeight: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 14

                ScrollView {
                    clip: true
                    implicitWidth: Math.round(mainColumn.width / 2)
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Component.onCompleted: {
                        if (background) {
                            background.visible = true;
                        background.opacity = 0.39; // Ro: the dawn scene shows through the list
                        }
                    }

                    contentItem: ListView {
                        id: layoutsView
                        model: layoutsProxy
                        delegate: LayoutDelegate {}
                        keyNavigationEnabled: true
                        activeFocusOnTab: true

                        onCurrentIndexChanged: {
                            variantProxy.invalidateFilter();
                        }
                    }
                }

                ScrollView {
                    clip: true
                    implicitWidth: Math.round(mainColumn.width / 2)
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Component.onCompleted: {
                        if (background) {
                            background.visible = true;
                        background.opacity = 0.39; // Ro: the dawn scene shows through the list
                        }
                    }

                    contentItem: ListView {
                        id: variantView
                        model: layoutsView.currentItem ? root.variantRows : []
                        delegate: LayoutDelegate {
                            required property var modelData
                            shortName: modelData.shortName
                            description: modelData.description
                            variantName: modelData.variantName
                        }
                        keyNavigationEnabled: true
                        activeFocusOnTab: true
                    }
                }
            }
        }
    }

    component LayoutDelegate: ItemDelegate {
        id: delegate

        width: ListView.view.width
        highlighted: ListView.isCurrentItem

        required property string shortName
        required property string description
        required property string variantName
        required property int index

        onClicked: {
            ListView.view.currentIndex = index;
            KeyboardUtil.layoutName = shortName;
            KeyboardUtil.layoutVariant = variantName;
            KeyboardUtil.applyLayout();
        }

        Accessible.name: delegate.description

        contentItem: Kirigami.TitleSubtitle {
            title: delegate.description
            wrapMode: Text.Wrap
        }
    }
}
