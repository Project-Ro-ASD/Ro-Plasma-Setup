// SPDX-FileCopyrightText: 2025 Kristen McWilliam <kristen@kde.org>
// SPDX-FileCopyrightText: Project Ro-ASD
//
// SPDX-License-Identifier: LGPL-2.1-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami

import org.kde.plasmasetup
import org.kde.plasmasetup.components as PlasmaSetupComponents

import org.kde.plasmasetup.hostnameutil

/**
* Page for setting the system's hostname.
*/
PlasmaSetupComponents.SetupModule {
    id: root

    available: HostnameUtil.hostnameIsDefault()

    /**
    * Whether the user has modified the field.
    */
    property bool hasEdited: false

    /**
    * True while we are waiting for the debounce timer to fire.
    */
    property bool validationPending: false

    /**
    * Whether the hostname entered is valid.
    */
    property bool debouncedHostnameValid: false

    /**
    * Validation message for the hostname entered.
    *
    * If empty, the hostname is valid.
    */
    property string debouncedHostnameMessage: ""

    function onPageActivated() {
        // Disallow these default hostnames, as they would break networking for
        // user shares.
        if (HostnameUtil.hostname === "localhost" || HostnameUtil.hostname === "localhost.localdomain") {
            let username = AccountController.username;
            let prefix = username.length > 0 ? username : "plasma";
            hostnameField.text = prefix + "-pc";
        }
        hostnameField.forceActiveFocus();
    }

    /**
    * Update the validation properties based on the current hostname field text.
    */
    function updateValidation() {
        debouncedHostnameValid = HostnameUtil.isHostnameValid(hostnameField.text);
        debouncedHostnameMessage = HostnameUtil.hostnameValidationMessage(hostnameField.text);
        validationPending = false;
    }

    Component.onCompleted: updateValidation()

    nextEnabled: !root.validationPending && root.debouncedHostnameValid

    contentItem: ScrollView {
        id: scroll
        anchors.fill: parent
        clip: true

        Item {
            id: centered

            width: scroll.availableWidth
            height: mainColumn.implicitHeight

            ColumnLayout {
                id: mainColumn

                anchors.top: parent.top
                anchors.topMargin: 0
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(root.cardWidth, 420)

                spacing: 0

                Kirigami.Icon {
                    id: deviceIcon

                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 72
                    Layout.preferredHeight: 72

                    source: "computer-symbolic"
                    opacity: 0.85
                }

                Label {
                    id: titleLabel

                    Layout.fillWidth: true
                    Layout.topMargin: 14
                    Layout.bottomMargin: 28

                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignHCenter
                    text: i18nc("@info:usagetip", "What should this device be called?")
                }

                Label {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 6

                    text: i18nc("@label:textbox", "Hostname:")
                    font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 0.92
                    font.weight: Font.Medium
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.75)
                }

                TextField {
                    id: hostnameField

                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredHeight: 44

                    inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText

                    text: HostnameUtil.hostname
                    onTextChanged: {
                        root.hasEdited = true;
                        root.validationPending = true;
                        validationDebouncer.reset();
                    }

                    onAccepted: {
                        if (root.nextEnabled) {
                            root.nextRequested();
                        }
                    }

                    onEditingFinished: {
                        HostnameUtil.hostname = text;
                        // `onEditingFinished` means the user pressed Enter or
                        // moved focus away so we want to validate immediately
                        // rather than waiting for the debouncer.
                        validationDebouncer.stop();
                        root.updateValidation();
                    }
                }

                Kirigami.InlineMessage {
                    Layout.fillWidth: true
                    Layout.topMargin: 6

                    visible: root.hasEdited && !root.validationPending && root.debouncedHostnameMessage.length > 0
                    text: root.debouncedHostnameMessage
                    type: Kirigami.MessageType.Error
                }

                PlasmaSetupComponents.Debouncer {
                    id: validationDebouncer
                    onDebounced: root.updateValidation()
                }
            }
        }
    }
}
