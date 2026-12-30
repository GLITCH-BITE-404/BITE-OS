import QtQuick
import "../"

Item {
    id: root
    enabled: false
    property rect frame: Qt.rect(0, 0, 0, 0)
    property real radius: 12
    property real sc: 1.0
    property string style: "blast"
    property string label: ""
    function s(v) { return v * root.sc; }

    readonly property color cRed: ThemeBackend.red
    readonly property color cCyan: ThemeBackend.sapphire
    readonly property color cNeon: ThemeBackend.green
    readonly property real cx: frame.x + frame.width / 2
    readonly property real cy: frame.y + frame.height / 2
    property real progress: 1.0
    property real jitter: 0
    property real power: 1.0
    property string activeStyle: style
    readonly property bool running: burstAnim.running
    property bool armed: false
    function stop() { burstAnim.stop(); progress = 1.0; }

    function fire(strength) {
        if (!BiteStyle.glitchOn || frame.width < 10) return;
        root.activeStyle = root.style;
        root.power = (strength === undefined ? 1.0 : strength) * (BiteStyle.glitchLoud ? 1.5 : 1.0);
        if (root.activeStyle === "reticle") labelText.decodeTo(root.label);
        else root.blastSeed = Math.random() * 100.0;
        burstAnim.restart();
    }

    NumberAnimation {
        id: burstAnim
        target: root; property: "progress"
        from: 0; to: 1
        duration: (root.activeStyle === "blast" ? 600 : 700) * (BiteStyle.glitchLoud ? 1.3 : 1.0) * BiteStyle.pace
        easing.type: Easing.OutCubic
    }
    Timer {
        interval: 40; repeat: true; running: root.running
        onTriggered: root.jitter = (Math.random() - 0.5) * 2
    }

    property real blastSeed: 0
    Loader {
        id: packFx
        active: root.activeStyle !== "reticle"
        visible: root.running || root.armed
        readonly property real margin: root.s(150) * root.power
        x: root.frame.x - margin; y: root.frame.y - margin
        width: root.frame.width + margin * 2; height: root.frame.height + margin * 2
        sourceComponent: ShaderEffect {
            property vector2d itemSize: Qt.vector2d(width, height)
            property vector4d frame: Qt.vector4d(packFx.margin, packFx.margin, root.frame.width, root.frame.height)
            property real progress: root.progress
            property real power: root.power
            property real jitter: root.jitter
            property real radius: root.radius
            property real seed: root.blastSeed
            property real scale: root.sc
            property color colRed: root.cRed
            property color colCyan: root.cCyan
            property color colMauve: ThemeBackend.mauve
            fragmentShader: BiteStyle.shader("popupFx", root.activeStyle)
        }
    }

    Repeater {
        model: 4
        delegate: Item {
            id: corner
            required property int index
            readonly property bool atRight: index === 1 || index === 2
            readonly property bool atBottom: index >= 2
            readonly property real slam: Math.max(0, 1.0 - root.progress * 3.0)
            readonly property real off: root.s(36) * root.power * slam
            readonly property real arm: root.s(root.activeStyle === "reticle" ? 34 : 26)
            readonly property real inset: root.activeStyle === "reticle" ? root.s(18) : root.s(-6)
            visible: root.running && root.activeStyle === "reticle"
            width: arm; height: arm
            x: (atRight ? root.frame.x + root.frame.width - arm - inset + off : root.frame.x + inset - off)
            y: (atBottom ? root.frame.y + root.frame.height - arm - inset + off : root.frame.y + inset - off)
            opacity: root.progress < 0.6 ? 1.0 : (1.0 - root.progress) / 0.4
            Rectangle { width: parent.width; height: root.s(3); color: root.cCyan; y: corner.atBottom ? parent.height - height : 0 }
            Rectangle { width: root.s(3); height: parent.height; color: root.cCyan; x: corner.atRight ? parent.width - width : 0 }
        }
    }

    Item {
        visible: root.running && root.activeStyle === "reticle"
        anchors.fill: parent
        readonly property real maxR: Math.min(root.frame.width, root.frame.height) * 0.22
        readonly property real lock: Math.min(1, root.progress / 0.35)
        readonly property real ringR: maxR * (1.8 - 0.8 * lock)
        readonly property real fade: root.progress < 0.65 ? 1.0 : (1.0 - root.progress) / 0.35
        id: reticle

        Repeater {
            model: [{ c: root.cRed, k: -1 }, { c: root.cCyan, k: 1 }, { c: "#ffffff", k: 0 }]
            delegate: Rectangle {
                required property var modelData
                width: reticle.ringR * 2; height: width; radius: width / 2
                x: root.cx - width / 2 + modelData.k * root.s(4) * root.jitter * (1 - reticle.lock * 0.7)
                y: root.cy - height / 2
                color: "transparent"
                border.width: Math.max(1, root.s(modelData.k === 0 ? 2 : 1.5))
                border.color: modelData.c
                opacity: reticle.fade * (modelData.k === 0 ? 0.9 : 0.7)
            }
        }
        Repeater {
            model: 12
            delegate: Rectangle {
                required property int index
                readonly property real a: index / 12 * Math.PI * 2 + (1 - reticle.lock) * 2.2
                width: root.s(3); height: root.s(10)
                x: root.cx + Math.cos(a) * reticle.ringR * 0.72 - width / 2
                y: root.cy + Math.sin(a) * reticle.ringR * 0.72 - height / 2
                rotation: a * 180 / Math.PI + 90
                color: root.cCyan
                opacity: reticle.fade * 0.8
            }
        }
        Repeater {
            model: 4
            delegate: Rectangle {
                required property int index
                readonly property bool horiz: index < 2
                readonly property int dir: index % 2 ? 1 : -1
                readonly property real gap: reticle.ringR * (1.05 + (1 - reticle.lock) * 1.2)
                readonly property real len: root.s(46)
                width: horiz ? len : root.s(2)
                height: horiz ? root.s(2) : len
                x: horiz ? (dir < 0 ? root.cx - gap - len : root.cx + gap) : root.cx - width / 2
                y: horiz ? root.cy - height / 2 : (dir < 0 ? root.cy - gap - len : root.cy + gap)
                color: "#ffffff"
                opacity: reticle.fade * 0.85
            }
        }
        Rectangle {
            width: root.s(6); height: width; radius: width / 2
            x: root.cx - width / 2; y: root.cy - height / 2
            color: root.cRed
            opacity: reticle.lock >= 1 ? reticle.fade : 0
        }
    }

    Text {
        id: labelText
        visible: root.running && root.activeStyle === "reticle" && root.label !== ""
        x: root.cx - width / 2
        y: root.cy + Math.min(root.frame.width, root.frame.height) * 0.22 * 1.05 + root.s(58)
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: root.s(15)
        font.bold: true
        color: root.cNeon
        opacity: root.progress < 0.65 ? 1.0 : (1.0 - root.progress) / 0.35
        property string target: ""
        property int resolved: 0
        function decodeTo(t) { target = t; resolved = 0; text = ""; decodeTimer.restart(); }
        Timer {
            id: decodeTimer
            interval: 24; repeat: true
            onTriggered: {
                let g = "!<>-_/[]{}=+*^?#0123456789ABCDEF";
                labelText.resolved += Math.max(1, Math.ceil(labelText.target.length / 14));
                let out = labelText.target.substring(0, labelText.resolved);
                for (let i = labelText.resolved; i < labelText.target.length; i++)
                    out += labelText.target[i] === " " ? " " : g[Math.floor(Math.random() * g.length)];
                labelText.text = out;
                if (labelText.resolved >= labelText.target.length) stop();
            }
        }
    }
}
