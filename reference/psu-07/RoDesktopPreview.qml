import QtQuick
import org.kde.kirigami as Kirigami

// Kurulum sonu masaüstü geçişi için sahte Ro görev çubuğu önizlemesi
Item {
    id: root

    property bool dark: true
    property bool reducedMotion: false
    property real uiScale: 1.0

    signal finished()

    // İç animasyon durumu (başlangıçta panel ekranın altında ve görünmez)
    property real panelSlide: 1.0
    property real panelOpacity: 0.0
    property real reveal: 0.0
    // Morph: panel bu dikdörtgenden (ekran koordinatı; ör. sihirbazın Bitir düğmesi) doğup yerine uzar.
    // Genişliği 0 ise eski davranış: alttan kayarak gelir.
    property rect morphFrom: Qt.rect(0, 0, 0, 0)
    property color morphColor: "#3059A6"
    property real morph: 1.0
    readonly property bool morphing: morphFrom.width > 0
    // loginReveal: Ro oturum açılışındaki KWin efekti (Ro-Theme platform/kwin/effects/ro-login-reveal) ile aynı:
    // panel kendi kenarından (alttan, yükseklik + 24 px) 280 ms OutCubic kayar; simgeler hazırdır, ayrı açılmaz.
    property bool loginReveal: false
    function lerp(a, b, t) { return a + (b - a) * t }
    property string clockText: Qt.formatTime(new Date(), "HH:mm")

    readonly property var taskIcons: [
        "system-file-manager",
        "utilities-terminal",
        "firefox",
        "preferences-system"
    ]
    readonly property var trayIcons: [
        "arrow-up",
        "network-wireless-symbolic",
        "bluetooth-symbolic",
        "audio-volume-high-symbolic",
        "notifications-symbolic"
    ]
    readonly property int itemCount: 1 + taskIcons.length + trayIcons.length + 1
    readonly property int staggerMs: 55
    readonly property int itemAnimMs: 260
    readonly property int revealDurationMs: (itemCount - 1) * staggerMs + itemAnimMs
    readonly property color trayIconColor: dark ? "#E6E9EF" : "#2A2E36"

    clip: true

    // Tek reveal sayacından (0..itemCount) öğe başına 0..1 ilerleme üretir
    function itemProgress(index) {
        const elapsed = (root.reveal / root.itemCount) * root.revealDurationMs
        const raw = (elapsed - index * root.staggerMs) / root.itemAnimMs
        return Math.max(0, Math.min(1, raw))
    }

    // Easing.OutBack (overshoot 1.4) karşılığı
    function easeOutBack(k) {
        const overshoot = 1.4
        const u = k - 1
        return 1 + u * u * ((overshoot + 1) * u + overshoot)
    }

    function play() {
        introAnim.stop()
        reducedTimer.stop()
        clockText = Qt.formatTime(new Date(), "HH:mm")

        if (reducedMotion) {
            panelSlide = 0.0
            panelOpacity = 1.0
            reveal = itemCount
            reducedTimer.restart()
            return
        }

        panelSlide = 1.0
        panelOpacity = 0.0
        reveal = 0.0
        if (loginReveal) {
            panelOpacity = 1.0
            reveal = itemCount
            loginAnim.restart()
        } else if (morphing) {
            morph = 0.0
            panelOpacity = 1.0
            morphAnim.restart()
        } else {
            introAnim.restart()
        }
    }

    // Sabit yüzen panel yuvası (y animasyonu çakışmasın diye dışarıda konumlanır)
    Item {
        id: panelSlot

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 8 * root.uiScale
        anchors.rightMargin: 8 * root.uiScale
        anchors.bottomMargin: 8 * root.uiScale
        height: 46 * root.uiScale

        Rectangle {
            id: panel

            // Morph sırasında konum/boyut/köşe/renk düğmeden panele geçer
            x: root.morphing ? root.lerp(root.morphFrom.x - panelSlot.x, 0, root.morph) : 0
            y: root.morphing ? root.lerp(root.morphFrom.y - panelSlot.y, 0, root.morph)
                             : root.panelSlide * (root.loginReveal ? Math.max(48, panelSlot.height + 24) + panelSlot.anchors.bottomMargin : 70 * root.uiScale)
            width: root.morphing ? root.lerp(root.morphFrom.width, parent.width, root.morph) : parent.width
            height: root.morphing ? root.lerp(root.morphFrom.height, parent.height, root.morph) : parent.height
            opacity: root.panelOpacity
            radius: root.morphing ? root.lerp(root.morphFrom.height / 2, 12 * root.uiScale, root.morph) : 12 * root.uiScale
            readonly property color restColor: root.dark ? "#2E2F33" : "#FEFEFE"
            color: root.morphing ? Qt.rgba(root.lerp(root.morphColor.r, restColor.r, root.morph), root.lerp(root.morphColor.g, restColor.g, root.morph),
                                           root.lerp(root.morphColor.b, restColor.b, root.morph), 1)
                                 : restColor
            border.width: Math.max(1, Math.round(1 * root.uiScale))
            border.color: root.dark ? "#24252A" : "#D9DCE1"

            // Sol: başlatıcı simgesi (sıra 0)
            Image {
                id: launcherIcon

                readonly property real appear: root.itemProgress(0)

                anchors.left: parent.left
                anchors.leftMargin: 14 * root.uiScale
                anchors.verticalCenter: parent.verticalCenter
                width: 26 * root.uiScale
                height: 26 * root.uiScale
                source: Qt.resolvedUrl("masaustu/ro-start.svg")
                sourceSize: Qt.size(
                    Math.max(1, Math.round(52 * root.uiScale)),
                    Math.max(1, Math.round(52 * root.uiScale))
                )
                fillMode: Image.PreserveAspectFit
                smooth: true
                opacity: appear
                scale: 0.6 + 0.4 * root.easeOutBack(appear)
            }

            // Orta: 4 görev simgesi (sıra 1..4)
            Row {
                id: taskRow

                anchors.centerIn: parent
                spacing: 6 * root.uiScale

                Repeater {
                    model: root.taskIcons

                    Item {
                        id: taskButton

                        required property string modelData
                        required property int index
                        readonly property real appear: root.itemProgress(1 + index)

                        width: 40 * root.uiScale
                        height: 36 * root.uiScale
                        opacity: appear
                        scale: 0.6 + 0.4 * root.easeOutBack(appear)

                        // İlk görev etkin vurgu kutusu
                        Rectangle {
                            id: activeHighlight

                            anchors.fill: parent
                            visible: taskButton.index === 0
                            radius: 8 * root.uiScale
                            color: root.dark
                                ? Qt.rgba(0.36, 0.52, 0.85, 0.30)
                                : Qt.rgba(0.19, 0.35, 0.65, 0.18)
                        }

                        // Etkin görev alt çizgisi
                        Rectangle {
                            id: activeIndicator

                            visible: taskButton.index === 0
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            width: 16 * root.uiScale
                            height: 3 * root.uiScale
                            radius: 1.5 * root.uiScale
                            color: "#5B8AE0"
                        }

                        Kirigami.Icon {
                            id: taskIcon

                            anchors.centerIn: parent
                            width: 30 * root.uiScale
                            height: 30 * root.uiScale
                            source: taskButton.modelData
                        }
                    }
                }
            }

            // Sağ: tepsi simgeleri (sıra 5..9) ve saat (sıra 10)
            Row {
                id: trayRow

                anchors.right: parent.right
                anchors.rightMargin: 18 * root.uiScale
                anchors.verticalCenter: parent.verticalCenter
                spacing: 14 * root.uiScale

                Repeater {
                    model: root.trayIcons

                    Kirigami.Icon {
                        id: trayIcon

                        required property string modelData
                        required property int index
                        readonly property real appear: root.itemProgress(1 + root.taskIcons.length + index)

                        anchors.verticalCenter: parent.verticalCenter
                        width: 20 * root.uiScale
                        height: 20 * root.uiScale
                        source: modelData
                        isMask: true
                        color: root.trayIconColor
                        opacity: appear
                        scale: 0.6 + 0.4 * root.easeOutBack(appear)
                    }
                }

                Text {
                    id: clockLabel

                    readonly property real appear: root.itemProgress(root.itemCount - 1)

                    anchors.verticalCenter: parent.verticalCenter
                    text: root.clockText
                    color: root.dark ? "#ECEFF4" : "#1E2128"
                    font.family: "Noto Sans"
                    font.weight: Font.DemiBold
                    font.pixelSize: Math.max(1, Math.round(19 * root.uiScale))
                    opacity: appear
                    scale: 0.6 + 0.4 * root.easeOutBack(appear)
                }
            }
        }
    }

    // Ana giriş animasyonu: panel kayması + 200 ms sonra sıralı simge belirme + 900 ms bekleme
    SequentialAnimation {
        id: introAnim

        ParallelAnimation {
            ParallelAnimation {
                NumberAnimation {
                    target: root
                    property: "panelSlide"
                    from: 1.0
                    to: 0.0
                    duration: 520
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: root
                    property: "panelOpacity"
                    from: 0.0
                    to: 1.0
                    duration: 520
                    easing.type: Easing.OutCubic
                }
            }

            SequentialAnimation {
                PauseAnimation { duration: 200 }
                NumberAnimation {
                    target: root
                    property: "reveal"
                    from: 0.0
                    to: root.itemCount
                    duration: root.revealDurationMs
                    easing.type: Easing.Linear
                }
            }
        }

        PauseAnimation { duration: 900 }
        ScriptAction { script: root.finished() }
    }

    // Morph: düğme önce eni boyunca panele uzar (hafif yaylanır), sonra simgeler sırayla açılır
    SequentialAnimation {
        id: morphAnim
        NumberAnimation { target: root; property: "morph"; from: 0; to: 1; duration: 780; easing.type: Easing.InOutCubic }
        NumberAnimation { target: root; property: "reveal"; from: 0; to: root.itemCount; duration: root.revealDurationMs; easing.type: Easing.Linear }
        PauseAnimation { duration: 900 }
        ScriptAction { script: root.finished() }
    }

    SequentialAnimation {
        id: loginAnim
        NumberAnimation { target: root; property: "panelSlide"; from: 1; to: 0; duration: 280; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 1000 }
        ScriptAction { script: root.finished() }
    }

    // Azaltılmış hareket zamanlayıcısı
    Timer {
        id: reducedTimer

        interval: 400
        repeat: false
        onTriggered: root.finished()
    }
}
