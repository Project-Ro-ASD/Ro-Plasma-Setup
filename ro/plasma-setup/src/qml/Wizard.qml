// SPDX-FileCopyrightText: 2023 Devin Lin <devin@kde.org>
// SPDX-FileCopyrightText: 2025 Kristen McWilliam <kristen@kde.org>
// SPDX-FileCopyrightText: 2026 Tiziano Gaia <ti.gaia@proton.me>
//
// SPDX-License-Identifier: GPL-2.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasmasetup
import org.kde.plasmasetup.components as PlasmaSetupComponents

Kirigami.Page {
    id: root

    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0

    property int currentIndex: -1
    readonly property int stepCount: stepsRepeater.count
    property bool showingLanding: true

    // filled by items
    property Control currentStepItem: null
    property Control nextStepItem: null
    property Control previousStepItem: null
    property PlasmaSetupComponents.SetupModule currentModule: null

    readonly property bool onFinalPage: currentIndex === (stepCount - 1)

    // Ro: full-screen dawn scene instead of the page background (PSU-07 G)
    background: Item {}
    // Ro: accessibility switches from the landing menu (default follows the system setting)
    property bool roReducedMotion: Kirigami.Units.longDuration === 0
    property bool roLargeText: false
    property bool roScreenReader: typeof RoAccessibility !== "undefined"
        ? RoAccessibility.screenReaderEnabled
        : false
    readonly property real roFontScale: roLargeText ? 1.25 : 1.0

    // Ro: keep the focused control in view when the page scrolls (keyboard use)
    readonly property Item roFocusItem: Window.activeFocusItem
    onRoFocusItemChanged: pageScroll.showItem(roFocusItem)

    // step animation
    // manually doing the animation is more performant and less glitchy with window resize than a SwipeView
    property real previousStepItemX: 0
    property real currentStepItemX: 0
    property real nextStepItemX: 0

    NumberAnimation on previousStepItemX {
        id: previousStepAnim
        duration: root.roReducedMotion ? 0 : 850 // Ro: slower slide
        easing.type: Easing.InOutCubic
        onFinished: {
            if (root.previousStepItemX != 0) {
                root.previousStepItem.visible = false;
            }
        }
    }

    NumberAnimation on currentStepItemX {
        id: currentStepAnim
        duration: root.roReducedMotion ? 0 : 850 // Ro: slower slide
        easing.type: Easing.InOutCubic
    }

    NumberAnimation on nextStepItemX {
        id: nextStepAnim
        duration: root.roReducedMotion ? 0 : 850 // Ro: slower slide
        easing.type: Easing.InOutCubic
        onFinished: {
            if (root.nextStepItemX != 0) {
                root.nextStepItem.visible = false;
            }
        }
    }

    onStepCountChanged: {
        // reset position
        requestPreviousPage();
    }

    function activateLanding(): void {
        // Ro: Main.qml calls this whenever the window becomes active. Without a card the
        // landing text would reappear behind the steps, so only fade it in on the landing.
        if (root.showingLanding) {
            landingComponent.activateLanding();
        }
    }

    function finishFinalPage(): void {
        // Finalize the initial setup process and exit the wizard.
        InitialStartUtil.finish();
    }

    function activatePage(item): void {
        if (item && item.module && typeof item.module.onPageActivated === "function") {
            item.module.onPageActivated();
        }
    }

    function requestNextPage(): void {
        if (previousStepAnim.running || currentStepAnim.running || nextStepAnim.running) {
            return;
        }

        previousStepItemX = 0;

        // Notify the next page/module it is being activated.
        //
        // Requires the module to implement an `onPageActivated` function.
        //
        // This allows the module to perform any necessary setup, and check if
        // any data it relies on has been updated since the last activation.
        if (currentIndex + 1 < stepCount) {
            activatePage(stepsRepeater.itemAt(currentIndex + 1));
        }

        currentIndex++;

        if (root.onFinalPage) {
            roFooter.finishButton.forceActiveFocus(Qt.TabFocusReason);
        }

        stepHeading.changeText(currentStepItem.name);

        currentStepItemX = root.width;
        currentStepItem.visible = true;

        previousStepAnim.to = -root.width;
        previousStepAnim.restart();
        currentStepAnim.to = 0;
        currentStepAnim.restart();
    }

    function requestPreviousPage(): void {
        if (previousStepAnim.running || currentStepAnim.running || nextStepAnim.running) {
            return;
        }

        if (currentIndex === 0) {
            root.showingLanding = true;
            landingComponent.activateLanding();
        } else {
            nextStepItemX = 0;

            currentIndex--;
            stepHeading.changeText(currentStepItem.name);

            activatePage(stepsRepeater.itemAt(currentIndex));

            currentStepItemX = -root.width;
            currentStepItem.visible = true;

            nextStepAnim.to = root.width;
            nextStepAnim.restart();
            currentStepAnim.to = 0;
            currentStepAnim.restart();
        }
    }

    // Ro: one scene behind the landing page and all steps
    RoBackdrop {
        id: roBackdrop
        anchors.fill: parent
        progress: root.showingLanding || root.stepCount < 2 ? 0 : root.currentIndex / (root.stepCount - 1)
        finale: !root.showingLanding && root.onFinalPage
        // Hills start high on the landing page and sink a little with every step, reaching the
        // bottom on the final page (dark: sunrise, light: sunset). Never driven by page content,
        // so there is no jump when a long page appears.
        hillDrop: 0.24 * progress
        contentBottom: root.showingLanding ? -1 : Math.min(roFooter.y, roMeasure.contentBottom(root.currentIndex))
    }

    RoMeasure {
        id: roMeasure
        repeater: stepsRepeater
        reference: root
        viewHeight: root.height
    }
    // Ro: measure a page once it is the visible step (layout settled on the next frame)
    onCurrentIndexChanged: {
        pageScroll.scrollTo(0);
        Qt.callLater(() => roMeasure.measure(root.currentIndex));
    }
    onShowingLandingChanged: Qt.callLater(() => roMeasure.measure(root.currentIndex))

    LandingComponent {
        id: landingComponent
        anchors.fill: parent

        landingActive: root.showingLanding
        /*
         * On desktop, the landing page remains visible as a backdrop while the wizard steps float over it as a card.
         * On mobile, the steps take up the full screen so the landing is hidden once the user navigates into the wizard (showingLanding becomes false).
         */
        visible: !Kirigami.Settings.isMobile || root.showingLanding

        onRequestNextPage: {
            root.showingLanding = false;
            stepHeading.changeText(root.currentStepItem.name);

            activatePage(root.currentStepItem);
        }

        reducedMotion: root.roReducedMotion
        largeText: root.roLargeText
        screenReader: root.roScreenReader
        onReducedMotionToggled: (enabled) => root.roReducedMotion = enabled
        onLargeTextToggled: (enabled) => root.roLargeText = enabled
        onScreenReaderToggled: (enabled) => {
            if (typeof RoAccessibility !== "undefined") {
                RoAccessibility.screenReaderEnabled = enabled;
            }
        }
    }

    PagesModel {
        id: pagesModel

        Component.onCompleted: reload()

        onLoaded: root.currentIndex = 0
    }

    Connections {
        target: pagesModel

        // onDataChanged will be emitted if the model reloads the translations
        // after the user chooses a language. We need to catch that since we are
        // using `changeText()` instead of a property binding.
        function onDataChanged(): void {
            if (root.currentIndex >= 0 && !root.showingLanding) {
                // Update the heading with the fresh translation from the model
                stepHeading.changeText(root.currentStepItem.name);
            }
        }
    }

    Item {
        id: stepsComponent
        anchors.fill: parent

        enabled: !root.showingLanding

        // animation when we switch to step stage
        opacity: root.showingLanding ? 0 : 1
        property real translateY: root.showingLanding ? overlaySteps.height : 0

        Behavior on opacity {
            NumberAnimation {
                duration: root.roReducedMotion ? 0 : 1000
                easing.type: Easing.OutExpo
            }
        }

        Behavior on translateY {
            NumberAnimation {
                duration: root.roReducedMotion ? 0 : 1000
                easing.type: Easing.OutExpo
            }
        }

        transform: Translate {
            y: stepsComponent.translateY
        }

        Rectangle {
            id: overlaySteps

            Kirigami.Theme.inherit: false
            Kirigami.Theme.colorSet: Kirigami.Theme.Window

            // Ro: no card; the steps float over the scene, slides are not cut at the card edge
            color: "transparent"
            clip: false

            radius: 0

            // Ro: everything between the top edge and the footer; each page takes the width it
            // needs (PageDelegate), so a long page is not cut while the screen has free space
            y: parent.height * 0.03
            width: parent.width
            height: parent.height - y - roFooter.height

            Behavior on height {
                NumberAnimation {
                    duration: root.roReducedMotion ? 0 : Kirigami.Units.longDuration
                    easing.type: Easing.InOutQuad
                }
            }

            // all steps are in this container
            ColumnLayout {
                id: container

                anchors.fill: parent

                // heading for all the wizard steps
                Label {
                    id: stepHeading
                    opacity: 0
                    horizontalAlignment: Text.AlignHCenter
                    // Ro heading: Inter SemiBold, 3 % of the screen height, near the top
                    font.family: "Inter"
                    font.weight: Font.DemiBold
                    font.pixelSize: Math.round(root.height * 0.03 * root.roFontScale)
                    font.letterSpacing: 0.3

                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: root.height * 0.05

                    property string toText

                    function changeText(text: string): void {
                        toText = text;
                        toHidden.restart();
                    }

                    NumberAnimation on opacity {
                        id: toHidden
                        duration: root.roReducedMotion ? 0 : 200
                        to: 0
                        onFinished: {
                            stepHeading.text = stepHeading.toText;
                            toShown.restart();
                        }
                    }

                    NumberAnimation on opacity {
                        id: toShown
                        duration: root.roReducedMotion ? 0 : 200
                        to: 1
                    }
                }

                // Ro: the page area is all the height above the footer. A page keeps its place
                // near the heading and grows down as far as its content needs; only what does
                // not fit even then scrolls, with a scroll bar and an arrow that show it.
                ScrollView {
                    id: pageScroll

                    readonly property real pageBase: Math.min(availableHeight,
                        Math.max(root.height * 0.5 * root.roFontScale, Kirigami.Units.gridUnit * 26))
                    readonly property real maxScroll: Math.max(0, contentHeight - availableHeight)
                    readonly property bool scrollable: maxScroll > 1
                    readonly property real position: (contentItem as Flickable)?.contentY ?? 0

                    function scrollTo(y: real): void {
                        const flickable = contentItem as Flickable;
                        if (flickable) {
                            flickable.contentY = Math.max(0, Math.min(maxScroll, y));
                        }
                    }

                    function showItem(target: Item): void {
                        if (!target || !scrollable) {
                            return;
                        }
                        let parentItem = target.parent;
                        while (parentItem && parentItem !== pageArea) {
                            parentItem = parentItem.parent;
                        }
                        if (!parentItem) {
                            return;
                        }
                        const margin = Kirigami.Units.gridUnit;
                        const top = target.mapToItem(pageArea, 0, 0).y - margin;
                        const bottom = top + target.height + 2 * margin;
                        if (top < position) {
                            scrollTo(top);
                        } else if (bottom > position + availableHeight) {
                            scrollTo(bottom - availableHeight);
                        }
                    }

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.topMargin: root.height * 0.02

                    contentWidth: availableWidth
                    contentHeight: pageArea.height
                    clip: true

                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    // Next to the page, not at the far edge of the screen
                    ScrollBar.vertical: ScrollBar {
                        parent: pageScroll
                        x: Math.min(pageScroll.width - width,
                                    (pageScroll.width + (root.currentStepItem?.width ?? 0)) / 2)
                        height: pageScroll.height
                        policy: pageScroll.scrollable ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                    }

                    Item {
                        id: pageArea
                        width: pageScroll.availableWidth
                        height: Math.max(pageScroll.availableHeight, root.currentStepItem?.height ?? 0)

                        // setup steps
                        Repeater {
                            id: stepsRepeater
                            model: pagesModel
                            delegate: PageDelegate {}
                            Layout.alignment: Qt.AlignHCenter
                        }
                    }
                }

                // bottom footer
                RowLayout {
                    id: stepFooter
                    visible: false // Ro: replaced by RoNavFooter

                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignBottom
                    Layout.margins: Kirigami.Units.gridUnit

                    Button {
                        Layout.alignment: Qt.AlignLeft

                        text: i18nc("@action:button", "Back")
                        icon.name: "arrow-left-symbolic"

                        onClicked: root.requestPreviousPage()

                        Keys.onEnterPressed: clicked()
                        Keys.onReturnPressed: clicked()
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Button {
                        Layout.alignment: Qt.AlignRight
                        // Nicer to have the arrow on the side it's pointing to
                        LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.LeftToRight // qmllint disable missing-property

                        visible: !root.onFinalPage
                        text: i18nc("@action:button", "Next")
                        icon.name: "arrow-right-symbolic"

                        enabled: root.currentModule.nextEnabled

                        onClicked: root.requestNextPage()

                        Keys.onEnterPressed: clicked()
                        Keys.onReturnPressed: clicked()
                    }

                    Button {
                        id: finishButton

                        Layout.alignment: Qt.AlignRight

                        visible: root.onFinalPage
                        text: i18nc("@action:button", "Finish")
                        icon.name: "dialog-ok-symbolic"

                        enabled: root.currentModule.nextEnabled

                        onClicked: {
                            // Ensure the `Finish` button can only be click once.
                            root.currentModule.nextEnabled = false;
                            // Finalize and exit the wizard.
                            root.finishFinalPage();
                        }

                        Keys.onEnterPressed: clicked()
                        Keys.onReturnPressed: clicked()
                    }
                }
            }
        }
    }

    // Ro: "there is more below", shown until the page is scrolled to its end
    Rectangle {
        readonly property bool shown: pageScroll.scrollable && !root.showingLanding
            && pageScroll.position < pageScroll.maxScroll - 1

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: roFooter.top
        anchors.bottomMargin: -height / 2
        width: Kirigami.Units.gridUnit * 2
        height: width
        radius: width / 2
        color: Kirigami.Theme.backgroundColor
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.3)
        visible: opacity > 0
        opacity: shown ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: root.roReducedMotion ? 0 : Kirigami.Units.longDuration
            }
        }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Kirigami.Units.iconSizes.small
            height: width
            source: "arrow-down-symbolic"
        }

        TapHandler {
            onTapped: pageScroll.scrollTo(pageScroll.position + pageScroll.availableHeight * 0.8)
        }
    }

    // Ro: Back / Next / Finish in the screen corners
    RoNavFooter {
        id: roFooter
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        visible: !root.showingLanding
        opacity: stepsComponent.opacity
        enabled: stepsComponent.enabled
        onFinalPage: root.onFinalPage
        nextEnabled: root.currentModule?.nextEnabled ?? false
        dark: roBackdrop.scene ? roBackdrop.scene.dark : true
        currentIndex: root.currentIndex
        stepCount: root.stepCount
        reducedMotion: root.roReducedMotion
        showDots: !root.showingLanding

        onBackClicked: root.requestPreviousPage()
        onNextClicked: root.requestNextPage()
        onFinishClicked: {
            // Ensure Finish can only be clicked once, like upstream.
            root.currentModule.nextEnabled = false;
            roExit.start();
        }
    }

    // Ro: Finish → dawn scene melts into the system's splash surface, then upstream finishes
    RoExit {
        id: roExit
        anchors.fill: parent
        content: overlaySteps
        footer: roFooter
        backdrop: roBackdrop
        dark: roFooter.dark
        onDone: root.finishFinalPage()
    }

    /*!
    * Delegate that represents each page in the wizard.
    */
    component PageDelegate: Control {
        id: item

        required property int index
        required property string name

        property PlasmaSetupComponents.SetupModule module: null

        Component.onCompleted: {
            module = pagesModel.pageItem(index);
            updateRootItems();
        }

        visible: index === 0 // the binding is broken later
        contentItem: item.module?.contentItem

        Binding {
            target: item.module
            property: "cardWidth"
            value: Math.min(
                Kirigami.Units.gridUnit * 30,
                item.width - item.leftPadding - item.rightPadding - Kirigami.Units.gridUnit * 2
            )
        }

        clip: false // Ro: pages slide across the whole screen
        topPadding: Kirigami.Units.gridUnit
        bottomPadding: 0
        leftPadding: Kirigami.Units.gridUnit
        rightPadding: Kirigami.Units.gridUnit

        // Ro: large text scales the UI font; child controls inherit this.
        font.pointSize: Math.round(Kirigami.Theme.defaultFont.pointSize * root.roFontScale)

        transform: Translate {
            x: {
                if (item.index === root.currentIndex - 1) {
                    return root.previousStepItemX;
                } else if (item.index === root.currentIndex + 1) {
                    return root.nextStepItemX;
                } else if (item.index === root.currentIndex) {
                    return root.currentStepItemX;
                }
                return 0;
            }
        }

        // Ro: a page that lays out cards side by side sets roWidePage on its module
        readonly property bool wide: item.module?.roWidePage ?? false // qmllint disable missing-property
        width: Math.min(parent.width - 2 * Kirigami.Units.gridUnit,
                        item.wide ? Kirigami.Units.gridUnit * 64
                                  : Math.max(root.width * 0.4, Kirigami.Units.gridUnit * 34))
        x: (parent.width - width) / 2
        // Ro: as tall as the content; pages with a list give it a small preferred height
        height: Math.max(pageScroll.pageBase,
                         (item.contentItem?.implicitHeight ?? 0) + item.topPadding + item.bottomPadding)

        function updateRootItems(): void {
            if (index === root.currentIndex) {
                root.currentStepItem = item;
                root.currentModule = module;
            } else if (index === root.currentIndex - 1) {
                root.previousStepItem = item;
            } else if (index === root.currentIndex + 1) {
                root.nextStepItem = item;
            }
        }

        // keep root properties updated
        Connections {
            target: root

            function onCurrentIndexChanged(): void {
                item.updateRootItems();
            }
        }

        // Allow modules to request the default "Next" action
        Connections {
            target: item.module

            function onNextRequested(): void {
                if (root.onFinalPage) {
                    return;
                }

                if (root.currentModule === item.module && item.module.nextEnabled) {
                    root.requestNextPage();
                }
            }
        }
    }
}
