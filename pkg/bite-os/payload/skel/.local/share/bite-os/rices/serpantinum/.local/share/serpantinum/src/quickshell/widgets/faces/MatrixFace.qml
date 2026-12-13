import QtQuick
import Quickshell
import "../../reusables"
import "../../"

Item {
    id: root
    anchors.fill: parent
    clip: true

    property real minWidth: 140
    property real minHeight: 110
    property real maxWidth: 1400
    property real maxHeight: 1000
    property real minAspect: 0.25
    property real maxAspect: 5.0
    property bool isRound: false

    property string glyphs: "ｱｲｳｴｵｶｷｸｹｺｻｼｽｾｿﾀﾁﾂﾃﾄﾅﾆﾇﾈﾉﾊﾋﾌﾍﾎﾏﾐﾑﾒﾓﾔﾕﾖﾗﾘﾙﾚﾛﾜﾝ0123456789:=*+<>"
    property string glyphFont: "Noto Sans CJK JP"
    property color cHead: ThemeBackend.text
    property color cTrail: ThemeBackend.mauve
    property bool glitch: false
    property bool previewMode: false
    property int pendingSteps: 1
    onPreviewModeChanged: if (previewMode) { pendingSteps = rows * 2; rain.requestPaint(); }

    readonly property real cell: Scaler.s(15)
    readonly property int cols: Math.min(90, Math.max(1, Math.floor(width / cell)))
    readonly property int rows: Math.max(1, Math.ceil(height / cell))
    readonly property string screenName: (QsWindow.window && QsWindow.window.screen) ? QsWindow.window.screen.name : ""
    readonly property bool active: root.visible && width > 0 && height > 0 && !BiteStyle.desktopCovered(root.screenName) && !root.previewMode

    property var heads: []
    property var speeds: []
    property var drawn: []
    property bool fresh: true

    function randomGlyph() { return glyphs.charAt(Math.floor(Math.random() * glyphs.length)); }

    function reset() {
        let h = [], s = [], d = [];
        for (let i = 0; i < cols; i++) {
            h.push(-Math.floor(Math.random() * rows * 1.5));
            s.push(0.35 + Math.random() * 0.55);
            d.push(-1);
        }
        heads = h; speeds = s; drawn = d; fresh = true;
        if (root.previewMode) root.pendingSteps = rows * 2;
        rain.requestPaint();
    }

    onColsChanged: reset()
    onCTrailChanged: reset()
    onCHeadChanged: reset()
    onRowsChanged: reset()
    Component.onCompleted: reset()

    Rectangle {
        anchors.fill: parent
        radius: ThemeBackend.clampedBorderRadius
        color: Qt.alpha(ThemeBackend.crust, 0.9)
    }

    Canvas {
        id: rain
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative

        onPaint: {
            const ctx = getContext("2d");
            const c = root.cell;
            if (root.fresh) {
                ctx.clearRect(0, 0, width, height);
                root.fresh = false;
            }
            const steps = Math.max(1, root.pendingSteps);
            root.pendingSteps = 1;
            for (let n = 0; n < steps; n++) {
                ctx.globalCompositeOperation = "destination-out";
                ctx.fillStyle = Qt.rgba(0, 0, 0, 0.09);
                ctx.fillRect(0, 0, width, height);
                ctx.globalCompositeOperation = "source-over";
                ctx.font = Math.round(c * 0.85) + "px '" + root.glyphFont + "'";
                ctx.textAlign = "center";
                ctx.textBaseline = "top";

                const h = root.heads, s = root.speeds, d = root.drawn;
                for (let i = 0; i < h.length; i++) {
                    h[i] += s[i];
                    const row = Math.floor(h[i]);
                    if (row === d[i]) continue;
                    const x = i * c + c / 2;
                    if (d[i] >= 0) {
                        ctx.clearRect(i * c, d[i] * c, c, c);
                        ctx.fillStyle = root.cTrail;
                        ctx.fillText(root.randomGlyph(), x, d[i] * c);
                    }
                    if (row > root.rows + 4) {
                        h[i] = -Math.floor(Math.random() * root.rows);
                        s[i] = 0.35 + Math.random() * 0.55;
                        d[i] = -1;
                        continue;
                    }
                    if (row >= 0) {
                        ctx.fillStyle = root.cHead;
                        ctx.fillText(root.randomGlyph(), x, row * c);
                        d[i] = row;
                    }
                }

                ctx.fillStyle = root.cTrail;
                for (let k = 0; k < 4; k++) {
                    const i = Math.floor(Math.random() * h.length);
                    const r = d[i] - 1 - Math.floor(Math.random() * 8);
                    if (r < 0) continue;
                    ctx.clearRect(i * c, r * c, c, c);
                    ctx.globalAlpha = 0.5;
                    ctx.fillText(root.randomGlyph(), i * c + c / 2, r * c);
                    ctx.globalAlpha = 1;
                }

                if (root.glitch && Math.random() < 0.12) {
                    const i = Math.floor(Math.random() * h.length);
                    if (d[i] >= 0) {
                        const jolt = (Math.random() < 0.5 ? -1 : 1) * c * (0.25 + Math.random() * 0.35);
                        ctx.fillStyle = Math.random() < 0.5 ? ThemeBackend.red : ThemeBackend.blue;
                        ctx.globalAlpha = 0.75;
                        for (let r = Math.max(0, d[i] - 5); r <= d[i]; r++)
                            ctx.fillText(root.randomGlyph(), i * c + c / 2 + jolt, r * c);
                        ctx.globalAlpha = 1;
                    }
                }
            }
        }
    }

    Timer {
        interval: BiteStyle.calm ? 133 : 66
        repeat: true
        running: root.active
        onTriggered: rain.requestPaint()
    }
}
