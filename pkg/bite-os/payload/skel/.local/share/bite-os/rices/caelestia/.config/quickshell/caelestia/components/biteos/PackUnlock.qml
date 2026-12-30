import QtQuick
import qs.services

Loader {
    id: root
    property string style: BiteStyle.unlockFx
    property real sc: 1.0
    property real progress: 0
    property bool warming: true
    property Item desk: null
    property Item cloth: null
    property var shot: null

    function play(): void {
        if (root.style !== "jaws" || !root.cloth || root.cloth.width < 1) {
            run.restart();
            return;
        }
        const dpr = Screen.devicePixelRatio;
        late.restart();
        const ok = root.cloth.grabToImage(r => {
            if (!late.running)
                return;
            late.stop();
            root.shot = r;
            run.restart();
        }, Qt.size(Math.round(root.cloth.width * dpr), Math.round(root.cloth.height * dpr)));
        if (!ok) {
            late.stop();
            run.restart();
        }
    }

    function reset(): void {
        late.stop();
        run.stop();
        root.progress = 0;
        root.shot = null;
    }

    active: root.style !== "" && root.style !== "plain"
    visible: root.progress > 0 || root.warming
    opacity: root.progress > 0 ? 1 : 0.004
    sourceComponent: ShaderEffect {
        property real hasDesk: root.desk ? 1 : 0
        property real hasCloth: root.shot && clothImage.status === Image.Ready ? 1 : 0
        property var cloth: Image {
            id: clothImage
            source: root.shot ? root.shot.url : ""
            cache: false
        }
        property var desk: ShaderEffectSource {
            sourceItem: root.desk
        }
        property vector2d itemSize: Qt.vector2d(width, height)
        property real progress: root.progress
        property real seed: 4
        property real scale: root.sc
        property color tint: Colours.palette.m3primary
        fragmentShader: BiteStyle.shader("unlock", root.style)
    }

    Timer {
        id: late
        interval: 150
        onTriggered: run.restart()
    }

    Timer {
        interval: 400
        running: root.active
        onTriggered: root.warming = false
    }

    NumberAnimation {
        id: run
        target: root
        property: "progress"
        from: 0
        to: 1
        duration: BiteStyle.unlockTimeOf(root.style)
    }
}
