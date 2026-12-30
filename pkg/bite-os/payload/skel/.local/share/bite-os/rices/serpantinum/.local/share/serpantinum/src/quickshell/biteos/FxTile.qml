import QtQuick
import QtQuick.Effects
import "../"
import "../reusables"

Rectangle {
    id: tile
    required property var rootObj
    property string kind: ""
    property string value: ""
    property string label: ""
    property bool selected: false
    property string rolled: "crt"
    readonly property bool playing: BiteStyle.preview === tile
    readonly property var shots: BiteStyle.shots
    readonly property bool ready: !!shots.desk
    property bool moving: false
    signal picked()

    function s(v) { return rootObj.s(v); }

    property real popScale: 1.0
    readonly property bool hovered: mouse.containsMouse

    implicitHeight: stage.height + name.implicitHeight + s(26)
    radius: ThemeBackend.borderRadius
    color: ThemeBackend.liquidGlass ? "transparent" : mouse.pressed ? Qt.darker(ThemeBackend.surface0, 1.15)
        : Qt.lighter(ThemeBackend.surface0, selected ? (hovered ? 1.30 : 1.24) : (hovered ? 1.10 : 1.0))
    Behavior on color { ColorAnimation { duration: 150 } }

    scale: (mouse.pressed ? 0.985 : hovered ? 1.015 : 1.0) * popScale
    Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutQuint } }

    SequentialAnimation {
        id: popAnim
        NumberAnimation { target: tile; property: "popScale"; to: 1.02; duration: 100; easing.type: Easing.OutQuad }
        NumberAnimation { target: tile; property: "popScale"; to: 1.0; duration: 400; easing.type: Easing.OutQuint }
    }

    GlassFill {
        anchors.fill: parent
        radius: parent.radius
        tintColor: ThemeBackend.surface0
        tintAmount: tile.selected ? 0.45 : 0.25
        press: mouse.pressed ? 0.8 : tile.hovered ? 0.25 : 0
        Behavior on press { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
    }

    function play() {
        if (!visible || !scene.item) return;
        if (BiteStyle.preview && BiteStyle.preview !== tile) BiteStyle.preview.stop();
        BiteStyle.preview = tile;
        clock.hold();
    }

    function stop() {
        if (!tile.playing) return;
        tile.moving = false;
        BiteStyle.preview = null;
        if (scene.item) scene.item.end();
    }

    onVisibleChanged: if (!visible) tile.stop()
    Component.onDestruction: tile.stop()

    FrameAnimation {
        id: clock
        property int smooth: 0
        property real held: 0
        property real ran: 0
        property int again: 0
        running: tile.playing

        function hold() {
            again = 0;
            rewind();
        }
        function rewind() {
            smooth = 0; held = 0; ran = 0;
            tile.moving = false;
            scene.item.arm();
        }

        onTriggered: {
            if (!tile.moving) {
                held += frameTime;
                smooth = frameTime < 0.04 ? smooth + 1 : 0;
                if (!tile.ready && held > 4) { tile.stop(); return; }
                if (!tile.ready || (held < 1.5 && (held < 0.12 || smooth < 4))) return;
                tile.moving = true;
                scene.item.go();
                return;
            }
            ran += frameTime;
            if (frameTime > 0.1 && ran < 1.0 && again < 2) {
                again++;
                rewind();
            } else if (ran > 1.7 * Math.max(1, BiteStyle.pace)) {
                if (mouse.containsMouse) hold();
                else tile.stop();
            }
        }
    }

    Rectangle {
        id: corners
        anchors.fill: stage
        radius: ThemeBackend.borderRadius
        color: "black"
        visible: false
        layer.enabled: true
    }

    Item {
        id: stage
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: tile.s(8)
        height: Math.round(width * 9 / 16)
        clip: true
        opacity: tile.selected || tile.playing ? 1 : tile.hovered ? 0.9 : 0.6
        Behavior on opacity { NumberAnimation { duration: 150 } }
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: corners
        }

        Rectangle { anchors.fill: parent; color: ThemeBackend.crust }

        Loader {
            id: scene
            anchors.fill: parent
            asynchronous: true
            active: tile.visible && stage.width > 0
            sourceComponent: ({ notif: notifScene, popupFx: popupScene, popupAnim: popupScene, lock: lockScene, unlock: unlockScene })[tile.kind] || null
        }
    }

    Text {
        id: name
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: tile.s(10)
        text: tile.label
        elide: Text.ElideRight
        font.family: ThemeBackend.fontFamily
        font.pixelSize: tile.s(13)
        font.weight: Font.Bold
        color: ThemeBackend.text
        opacity: tile.selected ? 1 : 0.7
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: tile.play()
        onClicked: {
            popAnim.start();
            Sounds.playSfx("reusables/clickbutton/click.wav");
            tile.picked();
            tile.play();
        }
    }

    component Shot: Image {
        property string of: ""
        source: tile.shots[of] ? tile.shots[of].url : ""
        smooth: true
        mipmap: true
    }

    Component {
        id: notifScene
        Item {
            id: box
            readonly property string at: String(Config.getSetting("notifications", {}).position || "top right")
            readonly property real cardW: tile.shots.cardW || 350
            readonly property real cardH: tile.shots.cardH || 70
            readonly property real sw: tile.shots.sw || 1920
            readonly property real sh: tile.shots.sh || 1080
            readonly property real k: width / (cardW * 1.3)
            readonly property real bar: SurfaceRegistry.barAutohide ? 0 : SurfaceRegistry.barThickness
            readonly property string edge: SurfaceRegistry.barPosition
            readonly property real cx: at.indexOf("center") >= 0 ? (sw - cardW) / 2 : at.indexOf("left") >= 0 ? tile.s(16) + (edge === "left" ? bar : 0) : sw - cardW - tile.s(16) - (edge === "right" ? bar : 0)
            readonly property real cy: at.indexOf("bottom") >= 0 ? sh - cardH - tile.s(12) - (edge === "bottom" ? bar : 0) : tile.s(12) + (edge === "top" ? bar : 0)
            readonly property real vx: Math.max(0, Math.min(sw - width / k, cx + cardW / 2 - width / k / 2))
            readonly property real vy: Math.max(0, Math.min(sh - height / k, cy + cardH / 2 - height / k / 2))

            function arm() { notifFx.arm(); }
            function go() { notifFx.enter(); }
            function end() { notifFx.finishNow(); }

            Shot { of: "desk"; x: -box.vx * box.k; y: -box.vy * box.k; width: box.sw * box.k; height: box.sh * box.k }
            Item {
                id: notifCard
                x: (box.cx - box.vx) * box.k
                y: (box.cy - box.vy) * box.k
                width: box.cardW * box.k
                height: box.cardH * box.k
                layer.enabled: notifFx.active
                layer.effect: notifFx.effect
                Shot { of: "card"; anchors.fill: parent }
                BiteNotifFx { id: notifFx; target: notifCard; style: tile.value }
            }
        }
    }

    Component {
        id: popupScene
        Item {
            id: box
            readonly property real k: width / (tile.shots.sw || 1920)
            property bool shown: true

            function arm() {
                shown = false;
                vfx.stop();
                vfx.armed = true;
            }
            function go() {
                shown = true;
                vfx.armed = false;
                if (tile.kind === "popupAnim") motion.open();
                else vfx.fire(1.0);
            }
            function end() {
                shown = true;
                vfx.armed = false;
            }

            PopupMotion { id: motion; style: tile.kind === "popupAnim" ? tile.value : "default"; sc: box.k }
            Shot { of: "desk"; anchors.fill: parent }
            Item {
                id: win
                anchors.centerIn: parent
                width: (tile.shots.popW || 1320) * box.k
                height: (tile.shots.popH || 825) * box.k
                opacity: box.shown ? 1 : 0
                Behavior on opacity { enabled: tile.moving; NumberAnimation { duration: 90 } }
                transform: [
                    Translate { x: motion.tx; y: motion.ty },
                    Scale {
                        origin.x: motion.originLeft ? 0 : win.width / 2
                        origin.y: motion.originTop ? 0 : win.height / 2
                        xScale: motion.sx; yScale: motion.sy
                    },
                    Rotation {
                        origin.x: motion.originLeft ? 0 : win.width / 2
                        origin.y: motion.originTop ? 0 : win.height / 2
                        axis: motion.axis
                        angle: motion.angle
                    }
                ]
                Shot { of: "pop"; anchors.fill: parent }
            }
            PopupVfx {
                id: vfx
                anchors.fill: parent
                frame: Qt.rect(win.x, win.y, win.width, win.height)
                radius: ThemeBackend.borderRadius * box.k
                sc: box.k * 1.6
                style: tile.kind === "popupFx" ? tile.value : "blast"
            }
        }
    }

    Component {
        id: lockScene
        Item {
            id: box
            property bool warm: true
            function arm() {}
            function go() {}
            function end() {}
            Timer { interval: 1600; running: tile.ready; onTriggered: box.warm = false }
            Shot { of: "lock"; anchors.fill: parent }
            DedsecLockLayer {
                visible: tile.ready && tile.value !== "plain"
                style: tile.value
                preview: true
                sc: 0.34
                paused: !tile.playing && !box.warm
            }
        }
    }

    Component {
        id: unlockScene
        Item {
            id: box
            property bool gone: false
            function arm() { seq.stop(); layer.unlocking = false; box.gone = false; }
            function go() { seq.restart(); }
            function end() { arm(); tile.rolled = BiteStyle.rollUnlock(tile.rolled); }
            SequentialAnimation {
                id: seq
                PauseAnimation { duration: 200 }
                PropertyAction { target: layer; property: "unlocking"; value: true }
                PauseAnimation { duration: BiteStyle.unlockTime }
                PropertyAction { target: box; property: "gone"; value: true }
                PropertyAction { target: layer; property: "unlocking"; value: false }
            }
            Shot { id: deskShot; of: "desk"; anchors.fill: parent }
            Item {
                anchors.fill: parent
                visible: !box.gone
                opacity: tile.value === "plain" && layer.unlocking ? 0 : 1
                scale: tile.value === "plain" && layer.unlocking ? 0.85 : 1
                Behavior on opacity { enabled: layer.unlocking; NumberAnimation { duration: 380; easing.type: Easing.InCubic } }
                Behavior on scale { enabled: layer.unlocking; NumberAnimation { duration: 380; easing.type: Easing.InCubic } }
                Shot { of: "lock"; anchors.fill: parent }
                DedsecLockLayer { id: layer; visible: tile.ready; style: BiteStyle.lockStyle; preview: true; unlockFx: tile.value === "random" ? tile.rolled : tile.value; desk: deskShot; sc: 0.34; paused: !tile.playing }
            }
        }
    }
}
