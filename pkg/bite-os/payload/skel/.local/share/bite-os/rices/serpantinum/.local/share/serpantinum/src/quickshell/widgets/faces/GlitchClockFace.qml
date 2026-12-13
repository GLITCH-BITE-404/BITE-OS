import QtQuick
import Quickshell
import "../../reusables"
import "../../"

Item {
    id: root
    anchors.fill: parent
    clip: true

    property string look: "split"
    property bool previewMode: false

    property real minWidth: 120
    property real minHeight: 50
    property real maxWidth: 1400
    property real maxHeight: 700
    property real minAspect: 1.2
    property real maxAspect: 6.0
    property bool isRound: false

    readonly property bool covered: BiteStyle.desktopCovered((QsWindow.window && QsWindow.window.screen) ? QsWindow.window.screen.name : "")
    readonly property bool live: root.visible && !root.covered && !root.previewMode && !BiteStyle.calm

    readonly property string timeText: DateTime.time !== "" ? DateTime.time : "00:00"
    readonly property real restSplit: Math.max(1, timeLayer.fontInfo.pixelSize * 0.025)
    property real split: restSplit
    property real sliceY: 0
    property real sliceH: 0
    property real sliceShift: 0
    property bool bursting: false

    readonly property real dateH: root.look === "scan" ? Math.min(root.height * 0.18, Scaler.s(22)) : 0
    readonly property real pad: Math.min(width, height) * 0.06

    component Digits: Text {
        width: root.width - 2 * root.pad
        height: root.height - 2 * root.pad - root.dateH
        text: root.timeText
        font.family: ThemeBackend.fontFamily
        font.weight: Font.Black
        font.pixelSize: height
        fontSizeMode: Text.Fit
        minimumPixelSize: 10
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    Item {
        id: stage
        x: root.pad
        y: root.pad
        width: root.width - 2 * root.pad
        height: root.height - 2 * root.pad - root.dateH

        Digits { x: -root.split; color: ThemeBackend.red; opacity: 0.75 }
        Digits { x: root.split; color: ThemeBackend.blue; opacity: 0.75 }
        Digits { id: timeLayer; color: ThemeBackend.text }

        Item {
            visible: root.bursting && root.sliceH > 0
            y: root.sliceY
            width: parent.width
            height: root.sliceH
            clip: true

            Rectangle { anchors.fill: parent; color: Qt.alpha(ThemeBackend.crust, 0.85) }
            Digits { x: root.sliceShift; y: -root.sliceY; color: ThemeBackend.mauve }
        }
    }

    Text {
        visible: root.look === "scan"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.pad * 0.6
        height: root.dateH
        text: "// " + (DateTime.fullDate !== "" ? DateTime.fullDate : DateTime.shortDate).toLowerCase()
        font.family: ThemeBackend.fontFamily
        font.pixelSize: root.dateH * 0.72
        color: ThemeBackend.mauve
        verticalAlignment: Text.AlignVCenter
    }

    Canvas {
        visible: root.look === "scan"
        anchors.fill: parent
        opacity: 0.12
        property color tint: ThemeBackend.crust
        onTintChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
            let ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.fillStyle = ThemeBackend.crust.toString();
            let step = Math.max(3, Math.round(Scaler.s(3)));
            for (let y = 0; y < height; y += step) ctx.fillRect(0, y, width, Math.max(1, Math.round(step / 2)));
        }
    }

    function frame() {
        let h = stage.height;
        root.split = root.restSplit * (2 + Math.random() * 4) * (Math.random() < 0.5 ? -1 : 1);
        root.sliceH = h * (0.12 + Math.random() * 0.22);
        root.sliceY = Math.random() * Math.max(1, h - root.sliceH);
        root.sliceShift = (Math.random() < 0.5 ? -1 : 1) * stage.width * (0.02 + Math.random() * 0.05);
    }

    function settle() {
        root.bursting = false;
        root.split = root.restSplit;
    }

    onLiveChanged: if (!live) { burstTimer.stop(); root.settle(); }

    Timer {
        id: idleTimer
        interval: 3000 + Math.floor(Math.random() * 4000)
        repeat: true
        running: root.live
        onTriggered: {
            interval = 3000 + Math.floor(Math.random() * 4000);
            burstTimer.left = 3 + Math.floor(Math.random() * 3);
            root.bursting = true;
            root.frame();
            burstTimer.restart();
        }
    }

    Timer {
        id: burstTimer
        property int left: 0
        interval: 55
        repeat: true
        onTriggered: {
            left -= 1;
            if (left <= 0) { stop(); root.settle(); return; }
            root.frame();
        }
    }
}
