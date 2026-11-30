// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import org.kde.kirigami as Kirigami

/*!
 * Plays the Finish transition (fade UI, then morph backdrop into the splash blur
 * wallpaper) and signals Wizard to complete the setup (Ro-Theme-Docs 26, PSU-07).
 */
Item {
    id: exitOverlay

    property Item content
    property Item footer
    property Item backdrop
    property bool dark: true

    signal done()

    property bool _started: false
    property bool _done: false
    property bool _waitingForBlur: false

    visible: false
    enabled: visible

    function start(): void {
        if (_started) {
            return;
        }
        _started = true;
        exitOverlay.visible = true;
        exitOverlay.forceActiveFocus();

        if (Kirigami.Units.longDuration === 0) {
            if (content) {
                content.opacity = 0;
            }
            if (footer) {
                footer.opacity = 0;
            }
            _finish();
            return;
        }

        fadeAnim.start();
    }

    function _beginMorph(): void {
        if (blurWall.status === Image.Ready) {
            morphAnim.start();
        } else if (blurWall.status === Image.Loading) {
            _waitingForBlur = true;
        } else {
            _finish();
        }
    }

    function _finish(): void {
        if (_done) {
            return;
        }
        _done = true;
        done();
    }

    // Preload look-and-feel splash blur image asynchronously while the wizard runs
    Image {
        id: blurWall
        anchors.fill: parent
        source: "file:///usr/share/plasma/look-and-feel/"
            + (exitOverlay.dark ? "org.ro.dark" : "org.ro.light")
            + "/contents/splash/wallpaper-blur.jpg"
        sourceSize.width: exitOverlay.width
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        opacity: 0
        scale: 1.12

        onStatusChanged: {
            if (!exitOverlay._waitingForBlur) {
                return;
            }
            if (status === Image.Ready) {
                exitOverlay._waitingForBlur = false;
                morphAnim.start();
            } else if (status === Image.Error || status === Image.Null) {
                exitOverlay._waitingForBlur = false;
                exitOverlay._finish();
            }
        }
    }

    // Swallow all pointer input once active after start()
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onWheel: wheel => {
            wheel.accepted = true;
        }
    }

    // Step 1: fade out content and footer
    ParallelAnimation {
        id: fadeAnim
        NumberAnimation {
            target: exitOverlay.content
            property: "opacity"
            to: 0
            duration: 400
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: exitOverlay.footer
            property: "opacity"
            to: 0
            duration: 400
            easing.type: Easing.OutQuad
        }
        onFinished: exitOverlay._beginMorph()
    }

    // Step 2: leave scene and morph into the splash blur image
    SequentialAnimation {
        id: morphAnim
        ScriptAction {
            script: {
                if (exitOverlay.backdrop && exitOverlay.backdrop.scene
                        && typeof exitOverlay.backdrop.scene.leave === "function") {
                    exitOverlay.backdrop.scene.leave();
                }
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: exitOverlay.backdrop
                property: "scale"
                from: 1.0
                to: 1.08
                duration: 1200
                easing.type: Easing.InOutCubic
            }
            NumberAnimation {
                target: blurWall
                property: "opacity"
                from: 0
                to: 1
                duration: 1200
                easing.type: Easing.InOutCubic
            }
            NumberAnimation {
                target: blurWall
                property: "scale"
                from: 1.12
                to: 1.0
                duration: 1200
                easing.type: Easing.InOutCubic
            }
        }
        onFinished: exitOverlay._finish()
    }
}
