import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../../reusables"
import "../../"

Item {
    id: root
    anchors.fill: parent

    property bool previewMode: false
    property bool inRedactor: false
    enabled: !root.previewMode && !root.inRedactor

    property real minWidth: 80
    property real minHeight: 80
    property real maxWidth: 900
    property real maxHeight: 900
    property real minAspect: 0.4
    property real maxAspect: 2.5
    property bool isRound: false

    readonly property bool covered: BiteStyle.desktopCovered((QsWindow.window && QsWindow.window.screen) ? QsWindow.window.screen.name : "")
    readonly property bool live: root.visible && !root.covered && !root.previewMode
    readonly property string poolDir: Quickshell.env("HOME") + "/.config/glitch/icons"

    property var pool: []
    property int pick: -1
    property int spinsLeft: 0
    readonly property string current: (root.pick >= 0 && root.pick < root.pool.length) ? root.pool[root.pick] : ""

    function randomOther() {
        if (root.pool.length < 2) return root.pool.length - 1;
        let n = root.pick;
        while (n === root.pick) n = Math.floor(Math.random() * root.pool.length);
        return n;
    }

    function roll() {
        if (root.pool.length === 0 || spinTimer.running) return;
        if (BiteStyle.calm || root.pool.length < 2) { root.pick = root.randomOther(); return; }
        root.spinsLeft = 9;
        spinTimer.interval = 45;
        spinTimer.start();
    }

    Process {
        id: poolProc
        running: false
        command: ["bash", "-c", "find \"$1\" -maxdepth 1 -type f -iregex '.*\\.\\(png\\|jpe?g\\|gif\\|webp\\|bmp\\)' | sort", "_", root.poolDir]
        stdout: StdioCollector {
            onStreamFinished: {
                root.pool = this.text.split("\n").filter(l => l !== "");
                if (root.pick < 0 || root.pick >= root.pool.length) root.pick = root.pool.length > 0 ? Math.floor(Math.random() * root.pool.length) : -1;
            }
        }
    }

    Component.onCompleted: poolProc.running = true
    onCoveredChanged: if (!covered && visible) poolProc.running = true

    Timer {
        id: spinTimer
        repeat: true
        onTriggered: {
            root.pick = root.randomOther();
            root.spinsLeft -= 1;
            interval = Math.round(interval * 1.28);
            if (root.spinsLeft <= 0) { stop(); flash.restart(); }
        }
    }

    Rectangle {
        id: frame
        anchors.fill: parent
        radius: ThemeBackend.clampedBorderRadius
        color: Qt.alpha(ThemeBackend.crust, 0.9)
        border.width: 1
        border.color: Qt.alpha(ThemeBackend.mauve, hover.hovered ? 0.7 : 0.3)
        Behavior on border.color { ColorAnimation { duration: 150 } }
    }

    Item {
        id: pic
        anchors.fill: parent
        anchors.margins: Scaler.s(4)
        visible: false
        layer.enabled: true

        AnimatedImage {
            id: img
            anchors.fill: parent
            source: root.current !== "" ? "file://" + root.current : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            playing: root.live
        }
    }

    Rectangle {
        id: picMask
        anchors.fill: pic
        radius: Math.max(0, ThemeBackend.clampedBorderRadius - Scaler.s(3))
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: pic
        source: pic
        maskEnabled: true
        maskSource: picMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }

    Rectangle {
        id: tintR
        anchors.fill: pic
        radius: picMask.radius
        color: ThemeBackend.red
        opacity: 0
        transform: Translate { x: -Scaler.s(6) * tintR.opacity }
    }

    Rectangle {
        id: tintB
        anchors.fill: pic
        radius: picMask.radius
        color: ThemeBackend.blue
        opacity: 0
        transform: Translate { x: Scaler.s(6) * tintB.opacity }
    }

    ParallelAnimation {
        id: flash
        SequentialAnimation {
            NumberAnimation { target: tintR; property: "opacity"; to: 0.35; duration: 40 }
            NumberAnimation { target: tintR; property: "opacity"; to: 0; duration: 220; easing.type: Easing.OutCubic }
        }
        SequentialAnimation {
            PauseAnimation { duration: 30 }
            NumberAnimation { target: tintB; property: "opacity"; to: 0.35; duration: 40 }
            NumberAnimation { target: tintB; property: "opacity"; to: 0; duration: 220; easing.type: Easing.OutCubic }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: root.pool.length === 0
        text: "no logos in\n~/.config/glitch/icons"
        horizontalAlignment: Text.AlignHCenter
        font.family: ThemeBackend.fontFamily
        font.pixelSize: Scaler.s(11)
        color: ThemeBackend.subtext0
    }

    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Scaler.s(8)
        width: rollLabel.implicitWidth + Scaler.s(12)
        height: rollLabel.implicitHeight + Scaler.s(6)
        radius: height / 2
        color: Qt.alpha(ThemeBackend.crust, 0.8)
        opacity: hover.hovered && root.pool.length > 1 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }

        Text {
            id: rollLabel
            anchors.centerIn: parent
            text: "󰑓 roll"
            font.family: ThemeBackend.fontFamily
            font.pixelSize: Scaler.s(11)
            color: ThemeBackend.mauve
        }
    }

    HoverHandler {
        id: hover
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        enabled: root.enabled
        onTapped: root.roll()
    }
}
