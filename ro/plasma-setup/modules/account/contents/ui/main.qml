// SPDX-FileCopyrightText: 2025 Carl Schwan <carl@carlschwan.eu>
// SPDX-FileCopyrightText: 2025 Kristen McWilliam <kristen@kde.org>
// SPDX-FileCopyrightText: 2026 Jesús T. <hello.triplean.dev@gmail.com>
// SPDX-FileCopyrightText: 2026 Tiziano Gaia <ti.gaia@proton.me>
// SPDX-FileCopyrightText: Project Ro-ASD
//
// SPDX-License-Identifier: LGPL-2.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.components as KirigamiComponents

import org.kde.plasmasetup
import org.kde.plasmasetup.components as PlasmaSetupComponents

PlasmaSetupComponents.SetupModule {
    id: root

    available: !AccountController.hasExistingUsers

    /*!
    Whether the entered username is valid.
    */
    property bool usernameValid: AccountController.isUsernameValid(usernameField.text)

    /*!
    Message describing why the username is invalid, or empty if valid.
    */
    property string usernameValidationMessage: AccountController.usernameValidationMessage(usernameField.text)

    nextEnabled: root.usernameValid && passwordField.text.length > 0 && repeatField.text === passwordField.text

    /*!
     * Returns password strength level: 0 (empty), 1 (Zayıf), 2 (Orta), 3 (Güçlü).
     * Criteria: length >= 8, length >= 12, mixed case, digits, symbols.
     */
    function strengthLevel(pwd: string): int {
        if (pwd.length === 0) return 0;
        let score = 0;
        if (pwd.length >= 8) score++;
        if (pwd.length >= 12) score++;
        if (/[a-z]/.test(pwd) && /[A-Z]/.test(pwd)) score++;
        if (/[0-9]/.test(pwd)) score++;
        if (/[^a-zA-Z0-9]/.test(pwd)) score++;
        if (score <= 2) return 1;      // Zayıf
        if (score <= 4) return 2;      // Orta
        return 3;                      // Güçlü
    }

    function onPageActivated() {
        fullNameField.forceActiveFocus();
    }

    /*!
     * Ensures that the given item is visible within the scroll view.
     *
     * Moves the scroll position when necessary, leaving a small margin around
     * the item so that its associated form label remains visible as well.
     */
    function ensureVisible(item: Item): void {
        const flickable = scroll.contentItem;
        if (flickable.contentHeight <= flickable.height) {
            flickable.contentY = 0;
            return;
        }

        const itemPos = item.mapToItem(flickable.contentItem, 0, 0);
        const margin = Kirigami.Units.gridUnit;

        const itemTop = itemPos.y;
        const itemBottom = itemPos.y + item.height;
        const visibleTop = flickable.contentY;
        const visibleBottom = visibleTop + flickable.height;

        if (itemTop < visibleTop + margin) {
            flickable.contentY = Math.max(0, itemTop - margin);
        } else if (itemBottom > visibleBottom - margin) {
            flickable.contentY = Math.min(
                flickable.contentHeight - flickable.height,
                itemBottom - flickable.height + margin
            );
        }
    }

    contentItem: ScrollView {
        id: scroll
        clip: true

        Item {
            id: centered

            width: scroll.availableWidth
            height: mainColumn.implicitHeight

            // Ro: on short screens (e.g. 1280×800, where Wizard leaves ~382 px) the ~506 px form
            // would scroll; hiding the avatar and tightening vertical margins save `compactSaving` px
            // (~352 px total). Set imperatively: as a binding it would loop.
            property bool compact: false
            property bool updatingCompact: false
            readonly property real introTopGap: compact ? 0 : 14
            readonly property real headerBottomGap: compact ? 6 : 14
            readonly property real fieldGap: compact ? 8 : 18
            readonly property real groupGap: compact ? 12 : 28
            readonly property real labelGap: compact ? 4 : 6
            readonly property real compactSaving: 88 + 14 + (14 - 6) + 2 * (18 - 8) + (28 - 12) + 4 * (6 - 4)

            function updateCompact(): void {
                if (updatingCompact) {
                    return;
                }
                updatingCompact = true;
                const inlineWarningsHeight =
                    (usernameWarning.visible ? usernameWarning.implicitHeight + usernameWarning.Layout.topMargin : 0) +
                    (passwordWarning.visible ? passwordWarning.implicitHeight + passwordWarning.Layout.topMargin : 0);
                const fullHeight = mainColumn.implicitHeight - inlineWarningsHeight + (compact ? compactSaving : 0);
                compact = scroll.height > 0 && fullHeight > scroll.height;
                updatingCompact = false;
            }
            Connections {
                target: scroll
                function onHeightChanged(): void { centered.updateCompact(); }
            }
            Connections {
                target: mainColumn
                function onImplicitHeightChanged(): void { centered.updateCompact(); }
            }

            ColumnLayout {
                id: mainColumn

                anchors.top: parent.top
                anchors.topMargin: 0
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(root.cardWidth, 420)

                spacing: 0

                KirigamiComponents.AvatarButton {
                    id: avatar

                    Layout.alignment: Qt.AlignHCenter
                    visible: !centered.compact

                    // Square button
                    implicitWidth: 88
                    implicitHeight: implicitWidth

                    name: fullNameField.text

                    // Disabled so it doesn't act like a button, instead we use it
                    // as a simple avatar with user initial for now.
                    //
                    // TODO: Implement avatar selection
                    enabled: false
                }

                Label {
                    Layout.topMargin: centered.introTopGap
                    Layout.fillWidth: true

                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                    text: i18n("We need a few details to complete the setup.")
                }

                Item {
                    Layout.fillWidth: true
                    Layout.bottomMargin: centered.headerBottomGap
                    implicitHeight: Math.max(administratorLabel.implicitHeight, helpButton.implicitHeight)

                    Label {
                        id: administratorLabel

                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(
                            implicitWidth,
                            parent.width - helpButton.implicitWidth - Kirigami.Units.largeSpacing
                        )

                        text: i18nc("@info", "This user will be an administrator.")
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }

                    Kirigami.ContextualHelpButton {
                        id: helpButton

                        anchors.left: administratorLabel.right
                        anchors.verticalCenter: administratorLabel.verticalCenter

                        toolTipText: xi18nc("@info", "This user will have administrative privileges on the system.<nl/><nl/>This means that they can change system settings, install software, and access all files on the system.<nl/><nl/>Choose a strong password for this user.")
                    }
                }

                // ---- Group 1: full name + username ----

                Label {
                    Layout.fillWidth: true
                    Layout.bottomMargin: centered.labelGap

                    text: i18nc("@label:textbox", "Full Name")
                    font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 0.92
                    font.weight: Font.Medium
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.75)
                }

                TextField {
                    id: fullNameField

                    Layout.fillWidth: true
                    Layout.preferredHeight: 44

                    onActiveFocusChanged: {
                        if (activeFocus) {
                            Qt.callLater(() => root.ensureVisible(fullNameField));
                        }
                    }

                    property string previousText: ''
                    onTextChanged: {
                        if (usernameField.text.length === 0 || usernameField.text === previousText) {
                            usernameField.text = previousText = AccountController.sanitizeUsername(fullNameField.text)
                        }
                    }

                    Binding {
                        target: AccountController
                        property: 'fullName'
                        value: fullNameField.text
                    }
                }

                Label {
                    Layout.fillWidth: true
                    Layout.topMargin: centered.fieldGap
                    Layout.bottomMargin: centered.labelGap

                    text: i18nc("@label:textbox", "Username")
                    font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 0.92
                    font.weight: Font.Medium
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.75)
                }

                TextField {
                    id: usernameField

                    Layout.fillWidth: true
                    Layout.preferredHeight: 44

                    onActiveFocusChanged: {
                        if (activeFocus) {
                            Qt.callLater(() => root.ensureVisible(usernameField));
                        }
                    }

                    inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText

                    Binding {
                        target: AccountController
                        property: 'username'
                        value: usernameField.text
                    }
                }

                Kirigami.InlineMessage {
                    id: usernameWarning

                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    type: Kirigami.MessageType.Error
                    text: root.usernameValidationMessage
                    visible: root.usernameValidationMessage.length > 0 && usernameField.text.length > 0
                }

                // ---- Group 2: password + confirmation ----

                Label {
                    Layout.fillWidth: true
                    Layout.topMargin: centered.groupGap
                    Layout.bottomMargin: centered.labelGap

                    text: i18nc("@label:textbox", "Password")
                    font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 0.92
                    font.weight: Font.Medium
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.75)
                }

                Kirigami.PasswordField {
                    id: passwordField

                    Layout.fillWidth: true
                    Layout.preferredHeight: 44

                    onActiveFocusChanged: {
                        if (activeFocus) {
                            Qt.callLater(() => root.ensureVisible(passwordField));
                        } else {
                            passwordField.capsLockOn = false;
                        }
                    }

                    placeholderText: "" // Label above already indicates this
                    onTextChanged: debouncer.reset()

                    // Caps Lock QML'den okunamaz; harf tuşunda büyük/küçük harf Shift ile çelişirse açıktır.
                    property bool capsLockOn: false
                    Keys.onPressed: event => {
                        const t = event.text;
                        if (t.length !== 1 || t.toUpperCase() === t.toLowerCase()) {
                            return; // harf değil
                        }
                        const upper = t === t.toUpperCase();
                        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
                        passwordField.capsLockOn = upper !== shift;
                    }

                    Binding {
                        target: AccountController
                        property: 'password'
                        value: passwordField.text
                    }
                }

                Label {
                    Layout.fillWidth: true
                    Layout.topMargin: centered.fieldGap
                    Layout.bottomMargin: centered.labelGap

                    text: i18nc("@label:textbox", "Confirm Password")
                    font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 0.92
                    font.weight: Font.Medium
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.75)
                }

                Kirigami.PasswordField {
                    id: repeatField

                    Layout.fillWidth: true
                    Layout.preferredHeight: 44

                    onActiveFocusChanged: {
                        if (activeFocus) {
                            Qt.callLater(() => root.ensureVisible(repeatField));
                        }
                    }

                    placeholderText: "" // Label above already indicates this

                    onAccepted: {
                        if (root.nextEnabled) {
                            root.nextRequested();
                        }
                    }

                    onTextChanged: debouncer.reset()

                    onEditingFinished: {
                        debouncer.isTriggered = true;
                    }
                }

                PlasmaSetupComponents.Debouncer {
                    id: debouncer
                }

                // Güç çubuğu ve Caps Lock satırı her zaman yer kaplar; yazarken sayfa oynamaz.
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    spacing: 4

                    Item {
                        id: strengthBar
                        readonly property int level: root.strengthLevel(passwordField.text)
                        Layout.fillWidth: true
                        Layout.preferredHeight: 4
                        opacity: level > 0 ? 1 : 0

                        Row {
                            anchors.fill: parent
                            spacing: 4

                            Repeater {
                                model: 3
                                delegate: Rectangle {
                                    required property int index
                                    width: (strengthBar.width - 8) / 3
                                    height: strengthBar.height
                                    radius: 2
                                    // Seviye kadar parça dolar: 1 kırmızı, 2 sarı, 3 yeşil.
                                    color: index < strengthBar.level
                                        ? (strengthBar.level === 1 ? Kirigami.Theme.negativeTextColor
                                            : strengthBar.level === 2 ? Kirigami.Theme.neutralTextColor
                                            : Kirigami.Theme.positiveTextColor)
                                        : Qt.alpha(Kirigami.Theme.textColor, 0.15)
                                }
                            }
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        text: i18nc("@info:status", "Caps Lock is on")
                        color: Kirigami.Theme.neutralTextColor
                        font: Kirigami.Theme.smallFont
                        opacity: passwordField.capsLockOn ? 1 : 0
                    }
                }

                Kirigami.InlineMessage {
                    id: passwordWarning

                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    type: Kirigami.MessageType.Error
                    text: i18n("Passwords must match")
                    visible: passwordField.text !== "" && repeatField.text !== "" && passwordField.text !== repeatField.text && debouncer.isTriggered
                }
            }
        }
    }
}
