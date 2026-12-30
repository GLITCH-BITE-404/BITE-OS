import QtQuick
import qs.services

Item {
    id: root
    property Item target: parent
    property color edgeColor: Colours.palette.m3primary
    property real gap: 0
    property real seed: 0
    property string style: BiteStyle.notifFx
    property string activeStyle: style
    visible: false

    readonly property bool active: gap > 0.001 || glitch.active
    readonly property Component effect: biteEffect
    readonly property int slam: BiteStyle.glitchLoud ? 420 : 340

    function arm() {
        root.finishNow();
        root.activeStyle = root.style;
        if (BiteStyle.glitchOn && root.activeStyle !== "glitch") root.gap = 1.0;
    }

    function finishNow() {
        enterSmooth.stop(); enterAnim.stop();
        root.gap = 0;
    }

    function enter() {
        if (!BiteStyle.glitchOn) return;
        enterSmooth.stop(); enterAnim.stop();
        root.activeStyle = root.style;
        if (root.activeStyle === "glitch") {
            glitch.burst(0.8, 160);
            return;
        }
        root.gap = 1.0;
        if (root.activeStyle === "bite") enterAnim.restart(); else enterSmooth.restart();
    }

    GlitchBurst { id: glitch; target: root.target }

    SequentialAnimation {
        id: enterAnim
        PauseAnimation { duration: 60 }
        NumberAnimation { target: root; property: "gap"; to: 0; duration: root.slam * BiteStyle.pace; easing.type: Easing.InQuad }
        ScriptAction { script: glitch.burst(1.0, 0) }
        NumberAnimation { target: root; property: "gap"; to: 0.06; duration: 70; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "gap"; to: 0; duration: 110; easing.type: Easing.InQuad }
    }

    SequentialAnimation {
        id: enterSmooth
        NumberAnimation { target: root; property: "gap"; to: 0; duration: (BiteStyle.glitchLoud ? 640 : 520) * BiteStyle.pace; easing.type: Easing.OutCubic }
        ScriptAction { script: glitch.burst(0.6, 0) }
    }

    Timer {
        interval: 40; repeat: true
        running: root.active
        onTriggered: root.seed = Math.random() * 100.0
    }

    Component {
        id: biteEffect
        ShaderEffect {
            property vector2d itemSize: Qt.vector2d(width, height)
            property real gap: root.gap
            property real amount: glitch.amount
            property real seed: root.seed
            property color edgeColor: root.edgeColor
            fragmentShader: "file://" + BiteStyle.shaderDir + "/" + root.activeStyle + ".frag.qsb"
        }
    }
}
