// plasma-setup 6.8.2 Wizard.qml kartının taklidi (adım görünümü). Argümanlar:
// qml Host.qml -- <sayfa1.qml,sayfa2.qml,…> <duvar.png> <başlık1|başlık2|…> <çıktı.png> <rtl|ltr> <dil> [canli]
//   [tema=<uri>] [stil=kart|tam] [ilerleme=0..1] [sayfa=N] [dugme=-1|0|1|2] [dugmedosya=<uri>]
// stil=tam (G): kart saydam, şafak sahnesi tam ekran, Geri/İleri ekranın alt köşelerinde. Sayfa ilerledikçe ışık artar,
// tepeler iner ve en arka tepe sayfadaki içeriğin altında kalır. Canlıda Geri/İleri ve ←/→ sayfa değiştirir.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Window {
    id: win
    width: 1920; height: 1080; visible: true
    readonly property var allArgs: Qt.application.arguments
    readonly property bool live: allArgs.indexOf("canli") >= 0
    function opt(name, fallback) {
        const a = allArgs.find(x => x.startsWith(name + "="));
        return a ? a.slice(name.length + 1) : fallback;
    }
    readonly property bool full: opt("stil", "kart") === "tam"
    readonly property var args: allArgs.slice(allArgs.indexOf("--") + 1)
    readonly property var pagePaths: args[0].split(",")
    readonly property var titles: args[2].split("|")
    readonly property bool turkish: args[5] === "tr"
    readonly property bool reducedMotion: opt("hareket", "1") === "0"
    readonly property bool soundEnabled: opt("ses", "1") === "1"
    property bool leaving: false
    readonly property int buttonVariant: Number(opt("dugme", "-1"))
    // Sayfa geçişi: 0 süzülme, 1 kayma, 2 derinlik, 3 sıralı belirme
    readonly property int transition: Number(opt("gecis", "1"))
    property int current: Math.min(Number(opt("sayfa", "0")), pagePaths.length - 1)
    // Tek sayfa çizilirken ilerleme argümandan; çok sayfada sıradan
    readonly property real progress: pagePaths.length > 1 ? current / (pagePaths.length - 1) : Number(opt("ilerleme", "0"))

    visibility: live ? Window.FullScreen : Window.Windowed
    Shortcut { sequences: ["Escape", "Q"]; onActivated: Qt.quit() }
    Shortcut { sequence: "Right"; onActivated: win.go(1) }
    Shortcut { sequence: "Left"; onActivated: win.go(-1) }
    LayoutMirroring.enabled: args[4] === "rtl"
    LayoutMirroring.childrenInherit: true

    property int direction: 1
    // Kayıtta fare yok: fare=1 ise sahte imleç ekranda yavaşça bir döngü çizer (izleme ve iz efektleri görünsün)
    property real fakeT: 0
    readonly property real fakeX: opt("fare", "0") === "1" ? 0.6 * Math.cos(fakeT) : 0
    readonly property real fakeY: opt("fare", "0") === "1" ? 0.25 + 0.2 * Math.sin(fakeT * 2) : 0
    NumberAnimation on fakeT { from: 0; to: Math.PI * 2; duration: 5000; loops: Animation.Infinite; running: win.opt("fare", "0") === "1" }
    function go(step) {
        if (leaving) return;
        const next = Math.max(0, Math.min(pagePaths.length - 1, current + step));
        if (next === current) return;
        direction = step;
        current = next;
    }

    // Bitir: sahneyi uğurla, içeriği söndür ve masaüstü duvar kâğıdına geç
    function finish() {
        if (leaving) return;
        leaving = true;
        if (scene.item && typeof scene.item.leave === "function")
            scene.item.leave();
        if (reducedMotion)
            reducedExitAnim.start();
        else
            desktopExitAnim.start();
    }

    Image {   // LandingComponent: adım görünümünde duvar kâğıdı büyütülmüş, %30 karartma
        anchors.fill: parent
        source: "file://" + win.args[1]
        fillMode: Image.PreserveAspectCrop
        scale: 1.1
        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.3) }
    }

    Item {
        id: stepsComponent
        anchors.fill: parent

        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.Window
        readonly property color bg: Kirigami.Theme.backgroundColor
        readonly property bool darkScheme: (0.2126 * bg.r + 0.7152 * bg.g + 0.0722 * bg.b) < 0.5

        HoverHandler { id: pointer }

        Loader {   // G: şafak sahnesi tam ekran, kartın arkasında
            id: scene
            anchors.fill: parent
            active: win.full
            Component.onCompleted: {
                const tema = win.opt("tema", "").replace(/\/+$/, "");
                setSource(tema + "/DawnScene.qml", {
                    progress: Qt.binding(() => win.progress),
                    dark: Qt.binding(() => stepsComponent.darkScheme),
                    hillDrop: Qt.binding(() => pageArea.dropFor(win.current)),
                    sunStyle: Number(win.opt("gunes", "1")),
                    finaleStyle: Number(win.opt("bitis", "6")),
                    contentBottom: Qt.binding(() => pageArea.bottoms.length ? pageArea.bottoms[win.current] : -1),
                    finale: Qt.binding(() => win.pagePaths.length > 1 && win.current === win.pagePaths.length - 1),
                    reducedMotion: win.reducedMotion,
                    sound: win.soundEnabled,
                    soundDir: Qt.resolvedUrl((tema.length > 0 ? tema + "/" : "") + "ses"),
                    pointerX: Qt.binding(() => pointer.hovered ? pointer.point.position.x / win.width * 2 - 1 : win.fakeX),
                    pointerY: Qt.binding(() => pointer.hovered ? pointer.point.position.y / win.height * 2 - 1 : win.fakeY)
                });
            }
        }

        Rectangle {
            id: overlaySteps
            color: win.full ? "transparent" : stepsComponent.bg
            clip: true
            radius: Kirigami.Units.cornerRadius + 8
            anchors.centerIn: parent
            // G: içerik ekran ortasının biraz üstünde dursun (alt kısım tepelere kalır)
            anchors.verticalCenterOffset: win.full ? -parent.height * 0.12 : 0
            width: parent.width * 0.4
            height: parent.height * 0.7

            ColumnLayout {
                anchors.fill: parent
                Label {
                    id: heading
                    horizontalAlignment: Text.AlignHCenter
                    // G: Ro başlık yazısı (Inter SemiBold, pencere başlığıyla aynı aile), ekranın üst kısmında
                    font.family: win.full ? "Inter" : font.family
                    font.weight: win.full ? Font.DemiBold : Font.Normal
                    font.pixelSize: win.full ? Math.round(win.height * 0.03) : Math.round(18 * 4 / 3)
                    font.letterSpacing: win.full ? 0.3 : 0
                    Layout.fillWidth: true
                    Layout.topMargin: win.full ? win.height * 0.05 : Kirigami.Units.gridUnit
                    text: win.titles[Math.min(win.current, win.titles.length - 1)]
                    visible: text.length > 0
                    Behavior on text {
                        SequentialAnimation {
                            NumberAnimation { target: heading; property: "opacity"; to: 0; duration: 200 }
                            PropertyAction {}
                            NumberAnimation { target: heading; property: "opacity"; to: 1; duration: 200 }
                        }
                    }
                }
                Item {
                    id: pageArea
                    Layout.fillWidth: true
                    // G: sayfa alanı kısaltılır, içerik başlığa yaklaşır (KDE sayfaları içeriği alanda ortalar)
                    Layout.fillHeight: !win.full
                    Layout.preferredHeight: win.height * 0.5
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: win.full ? win.height * 0.02 : 0
                    clip: !win.full   // G: geçişler kart sınırında kesilmesin
                    // Görünen sayfadaki içeriğin alt kenarı (ekran koordinatı): sahne tepeleri bunun altında tutar
                    // Her sayfanın içerik alt kenarı (ekran koordinatı); tepeler içeriğin altında kalır
                    property var bottoms: []
                    property bool measuring: true   // açılışta bütün sayfalar bir kez görünür olup ölçülür
                    // Tepelerin inişi geri dönmez: o ana kadarki sayfaların gerektirdiği en büyük iniş + adım başına küçük ek
                    function dropFor(i) {
                        let need = 0;
                        for (let j = 0; j <= i && j < bottoms.length; j++)
                            need = Math.max(need, (bottoms[j] + win.height * 0.04) / win.height - 0.582);
                        return Math.max(0, need) + 0.025 * i;
                    }
                    function measureAll() {
                        const b = [];
                        for (let i = 0; i < delegates.count; i++) b.push(measure(i));
                        bottoms = b;
                        measuring = false;
                    }
                    function leavesOf(index) {
                        const d = delegates.itemAt(index), out = [];
                        const walk = (it, depth) => {
                            for (const ch of it.children) {
                                if (!ch.visible || ch.width <= 0 || ch.height <= 0) continue;
                                if (ch.children.length === 0 && String(ch).startsWith("QQuickItem")) continue;
                                if (/^(WheelFilterItem|QQuickMouseArea|ScrollBar|QQuickScrollBar)/.test(String(ch))) continue;
                                const container = ch.height > pageArea.height * 0.5 || !(ch instanceof Control) && !(ch instanceof Text);
                                if (depth < 8 && ch.children.length > 0 && container) walk(ch, depth + 1);
                                else out.push(ch);
                            }
                        };
                        if (d && d.contentItem) walk(d.contentItem, 0);
                        return out.sort((a, b) => a.mapToItem(null, 0, 0).y - b.mapToItem(null, 0, 0).y);
                    }
                    function measure(index) {
                        const d = delegates.itemAt(index);
                        const c = d ? d.contentItem : null;
                        if (!c) return 0;
                        let bottom = 0;
                        const walk = (it, depth) => {
                            for (const ch of it.children) {
                                if (!ch.visible || ch.opacity < 0.05 || ch.width <= 0 || ch.height <= 0) continue;
                                // Boş yer tutucular (Layout.fillHeight ile uzayan çıplak Item) içerik değildir
                                if (ch.children.length === 0 && String(ch).startsWith("QQuickItem")) continue;
                                // Görünmeyen yardımcılar (Kirigami kaydırma süzgeci, fare alanı, kaydırma çubuğu)
                                if (/^(WheelFilterItem|QQuickMouseArea|ScrollBar|QQuickScrollBar)/.test(String(ch))) continue;
                                // Sayfayı dolduran kapsayıcılar (yerleşim, kaydırma alanı, form) içerik değildir: içine bak
                                const container = ch.height > pageArea.height * 0.5 || !(ch instanceof Control) && !(ch instanceof Text);
                                if (depth < 8 && ch.children.length > 0 && container) {
                                    walk(ch, depth + 1);
                                } else {
                                    const b = ch.mapToItem(stepsComponent, 0, ch.height).y;
                                    bottom = Math.max(bottom, b);
                                }
                            }
                        };
                        walk(c, 0);
                        return bottom;
                    }
                    Timer { id: measureTimer; interval: 50; onTriggered: pageArea.measureAll() }
                    Component.onCompleted: measureTimer.start()

                    Repeater {
                        id: delegates
                        model: win.pagePaths
                        Control {
                            id: item
                            required property int index
                            required property string modelData
                            width: pageArea.width; height: pageArea.height
                            topPadding: Kirigami.Units.gridUnit
                            bottomPadding: 0
                            leftPadding: Kirigami.Units.gridUnit
                            rightPadding: Kirigami.Units.gridUnit
                            property QtObject module: null
                            contentItem: module ? module.contentItem : null
                            readonly property int offset: index - win.current
                            readonly property int tr: win.transition
                            visible: Math.abs(offset) <= 1 || pageArea.measuring
                            opacity: offset === 0 ? 1 : 0
                            // 0 süzülme: küçülüp yana kayarak söner, gelen gecikmeyle aşağıdan süzülür
                            // 1 kayma: sayfalar ekran genişliğinde yan yana kayar
                            // 2 derinlik: giden büyüyüp içinden geçilir, gelen uzaktan yaklaşır
                            // 3 sıralı belirme: sayfa öğeleri yukarıdan aşağı tek tek belirir
                            x: tr === 0 ? offset * Kirigami.Units.gridUnit * 4 : tr === 1 ? offset * win.width * 0.55 : 0
                            y: (tr === 0 || tr === 3) && offset !== 0 ? Kirigami.Units.gridUnit : 0
                            scale: offset === 0 ? 1 : tr === 0 ? 0.96 : tr === 2 ? (offset < 0 ? 1.15 : 0.85) : 1
                            Behavior on x { enabled: !win.reducedMotion; NumberAnimation { duration: item.tr === 1 ? 850 : 700; easing.type: item.tr === 1 ? Easing.InOutCubic : Easing.OutQuint } }
                            Behavior on y { enabled: !win.reducedMotion; NumberAnimation { duration: 700; easing.type: Easing.OutQuint } }
                            Behavior on scale { enabled: !win.reducedMotion; NumberAnimation { duration: item.tr === 2 ? 750 : 700; easing.type: Easing.OutCubic } }
                            Behavior on opacity {
                                SequentialAnimation {
                                    PauseAnimation { duration: item.offset === 0 && item.tr !== 1 ? 180 : 0 }
                                    NumberAnimation { duration: item.tr === 3 ? 1 : item.tr === 1 ? 700 : item.offset === 0 ? 520 : 260; easing.type: Easing.OutCubic }
                                }
                            }
                            // Sıralı belirme: görünür yaprak öğeler yukarıdan aşağı sırayla açılır
                            property var leaves: []
                            property real stag: 0
                            onStagChanged: { for (let i = 0; i < leaves.length; i++) leaves[i].opacity = Math.max(0, Math.min(1, stag - i)); }
                            NumberAnimation { id: stagAnim; target: item; property: "stag"; from: 0; duration: 0; easing.type: Easing.Linear }
                            onOffsetChanged: if (tr === 3 && offset === 0) {
                                leaves = pageArea.leavesOf(index);
                                stag = 0;
                                stagAnim.to = leaves.length + 1;
                                stagAnim.duration = (leaves.length + 1) * 110;
                                stagAnim.restart();
                            }
                            Binding {
                                target: item.module; when: item.module !== null
                                property: "cardWidth"
                                value: Math.min(Kirigami.Units.gridUnit * 30,
                                                item.width - item.leftPadding - item.rightPadding - Kirigami.Units.gridUnit * 2)
                            }
                            Component.onCompleted: {
                                const c = Qt.createComponent("file://" + modelData);
                                if (c.status !== Component.Ready) { console.warn("SAYFA HATASI", c.errorString()); Qt.exit(1); return; }
                                module = c.createObject(item);
                            }
                        }
                    }
                }
                Item { visible: win.full; Layout.fillHeight: true }
                Footer {
                    visible: !win.full
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignBottom
                    Layout.margins: Kirigami.Units.gridUnit
                }
            }
        }

        Footer {   // G: Geri sol alt, İleri sağ alt köşe
            id: footer
            visible: win.full
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Kirigami.Units.gridUnit * 2 }
        }

        // Masaüstü geçişi: altta sahne kararması, üstte duvar kâğıdı katmanı
        // Bitir → sistem. Gerçek açılıştaki sırayla: sahne, Ro açılış ekranının bulanık duvar kâğıdı yüzeyine dönüşür
        // (splash/wallpaper-blur.jpg); sonra Ro'nun KWin efekti ro-login-reveal'ın aynısı oynar: bulanık yüzey 200 ms'de
        // söner, masaüstü 14 px aşağıdan 1.03 → 1.0 yakınlaşarak yerine oturur, panel alttan kayar (280 ms, OutCubic).
        Item {
            id: desktop
            anchors.fill: parent
            visible: blurWall.opacity > 0 || sharpWall.opacity > 0
            Image {
                id: sharpWall
                anchors.fill: parent
                // Ro global temasının duvar kâğıdı (cek.py look-and-feel defaults'tan bulur)
                source: "file://" + win.opt("masaustu", win.args[1])
                sourceSize.width: win.width
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                opacity: 0
                property real rise: 0
                transform: Translate { y: sharpWall.rise }
            }
            Image {
                id: blurWall
                anchors.fill: parent
                source: win.opt("acilis", "") ? "file://" + win.opt("acilis", "").replace(/Splash\.qml$/, "wallpaper-blur.jpg") : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: 0
                scale: 1.12
            }
            Loader {
                id: desk
                anchors.fill: parent
                Component.onCompleted: setSource(win.opt("tema", "").replace(/\/+$/, "") + "/RoDesktopPreview.qml", {
                    dark: Qt.binding(() => stepsComponent.darkScheme),
                    reducedMotion: win.reducedMotion,
                    loginReveal: true,
                    uiScale: win.height / 1080
                })
                Connections {
                    target: desk.item
                    function onFinished() { Qt.quit() }
                }
            }
        }

        SequentialAnimation {
            id: desktopExitAnim
            // 1) Yazılar ve düğmeler söner, tepeler iner
            ParallelAnimation {
                NumberAnimation { target: overlaySteps; property: "opacity"; to: 0; duration: 400; easing.type: Easing.OutQuad }
                NumberAnimation { target: footer; property: "opacity"; to: 0; duration: 400; easing.type: Easing.OutQuad }
            }
            // 2) Morph: sahne büyüyüp erirken bulanık duvar kâğıdı içinden belirip yerine oturur
            ParallelAnimation {
                NumberAnimation { target: scene; property: "scale"; from: 1; to: 1.08; duration: 1200; easing.type: Easing.InOutCubic }
                NumberAnimation { target: blurWall; property: "opacity"; from: 0; to: 1; duration: 1100; easing.type: Easing.InOutCubic }
                NumberAnimation { target: blurWall; property: "scale"; from: 1.12; to: 1.0; duration: 1200; easing.type: Easing.InOutCubic }
            }
            // 3) Açılış yüzeyi kısa bir an durur (sistemde masaüstü hazırlanırken)
            PauseAnimation { duration: 500 }
            // 4) ro-login-reveal
            PropertyAction { target: sharpWall; property: "opacity"; value: 1 }
            PropertyAction { target: sharpWall; property: "scale"; value: 1.03 }
            PropertyAction { target: sharpWall; property: "rise"; value: 14 }
            ScriptAction { script: desk.item ? desk.item.play() : Qt.quit() }
            ParallelAnimation {
                NumberAnimation { target: blurWall; property: "opacity"; to: 0; duration: 200; easing.type: Easing.OutQuad }
                NumberAnimation { target: sharpWall; property: "rise"; to: 0; duration: 280; easing.type: Easing.OutCubic }
                NumberAnimation { target: sharpWall; property: "scale"; to: 1.0; duration: 280; easing.type: Easing.OutCubic }
            }
        }

        // Hareketi azalt: sahne → masaüstü, panel yerinde
        SequentialAnimation {
            id: reducedExitAnim
            PropertyAction { target: overlaySteps; property: "opacity"; value: 0 }
            PropertyAction { target: footer; property: "opacity"; value: 0 }
            PropertyAction { target: sharpWall; property: "opacity"; value: 1 }
            ScriptAction { script: { if (desk.item) { desk.item.loginReveal = false; desk.item.play(); } else Qt.quit(); } }
        }
    }

    component Footer: RowLayout {
        // Bitir geçişi için: Geri söner, İleri/Bitir panele dönüşür
        readonly property Item backButton: backNav
        readonly property Item nextButton: nextNav.item
        NavButton { id: backNav; back: true }
        Item { Layout.fillWidth: true }
        NavButton { id: nextNav; back: false }
    }

    // Düğme: dugme=-1 ise sistemin (KDE) düğmesi, 0/1/2 ise dugmedosya'daki RoNavButton'ın o çeşidi
    component NavButton: Loader {
        property bool back: true
        readonly property bool isFinish: !back && win.current === win.pagePaths.length - 1
        readonly property string label: win.LayoutMirroring.enabled
            ? (back ? "رجوع" : (isFinish ? "إنهاء" : "التالي"))
            : (win.turkish ? (back ? "Geri" : (isFinish ? "Bitir" : "İleri"))
                           : (back ? "Back" : (isFinish ? "Finish" : "Next")))
        readonly property string iconName: back ? "arrow-left-symbolic" : "arrow-right-symbolic"
        readonly property bool canGo: !win.leaving && (back ? win.current > 0 : true)
        Component.onCompleted: {
            const file = win.opt("dugmedosya", "");
            if (win.buttonVariant >= 0 && file.length > 0) {
                setSource(file, { variant: win.buttonVariant, primary: !back });
            } else {
                sourceComponent = kdeButton;
            }
        }
        onLoaded: {
            item.text = Qt.binding(() => label);
            item.icon.name = iconName;
            if (item.dark !== undefined) item.dark = Qt.binding(() => stepsComponent.darkScheme);
            item.enabled = Qt.binding(() => !win.leaving && (canGo || !win.live));
            item.clicked.connect(() => isFinish ? win.finish() : win.go(back ? -1 : 1));
        }
        Component {
            id: kdeButton
            // KDE düğmesi: İleri'de ok sağda olsun diye upstream gibi yansıtılır
            Button { text: label; icon.name: iconName; LayoutMirroring.enabled: !back && !win.LayoutMirroring.enabled }
        }
    }

    // Film şeridi: kareler=N:ms ise (canlı değilken) 600 ms sonra bir sonraki sayfaya geçer ve N kare kaydeder
    readonly property var frames: opt("kareler", "").split(":").map(Number)
    property int frame: 0
    // cikis=1: sayfaya geçmek yerine Bitir geçişini kaydeder
    Timer { interval: 600; running: !win.live && win.frames.length === 2; onTriggered: { win.opt("cikis", "0") === "1" ? win.finish() : win.go(1); frameTimer.start() } }
    Timer {
        id: frameTimer
        interval: win.frames[1] || 250; repeat: true
        onTriggered: {
            const k = win.frame++;
            win.contentItem.grabToImage(r => r.saveToFile(win.args[3].replace(/\.png$/, "-" + String(k).padStart(2, "0") + ".png")));
            if (win.frame >= win.frames[0]) { stop(); quitTimer.start(); }
        }
    }
    Timer { id: quitTimer; interval: 800; onTriggered: Qt.exit(0) }

    // fps=1 (canlı): her saniye kare sayısı ve en uzun kare süresi stdout'a; sayfalar kendiliğinden ilerler, bitişte 12 sn kalıp çıkar
    readonly property bool fpsLog: opt("fps", "0") === "1"
    property real lastSwap: 0
    property int swaps: 0
    property real worst: 0
    property int janks: 0
    onFrameSwapped: {
        if (!fpsLog) return;
        const now = Date.now();
        if (lastSwap > 0) {
            const dt = now - lastSwap;
            worst = Math.max(worst, dt);
            if (dt > 25) janks++;
        }
        lastSwap = now; swaps++;
    }
    Timer {
        interval: 1000; repeat: true; running: win.fpsLog
        onTriggered: {
            console.info("FPS sayfa=" + win.current + " kare=" + win.swaps + " en_uzun_ms=" + win.worst + " takilma=" + win.janks);
            win.swaps = 0; win.worst = 0; win.janks = 0;
        }
    }
    Timer {
        interval: win.current === win.pagePaths.length - 1 ? 12000 : 4000
        repeat: true; running: win.fpsLog && win.live
        onTriggered: win.current === win.pagePaths.length - 1 ? Qt.quit() : win.go(1)
    }

    Timer {
        // Durağan görüntü: sahne geçişleri (900 ms) ve karşılamanın ilk sözcüğü (900 ms açılış) bitmiş olsun
        interval: 1800; running: !win.live && win.frames.length !== 2
        onTriggered: win.contentItem.grabToImage(r => { r.saveToFile(win.args[3]); Qt.exit(0); })
    }
}
