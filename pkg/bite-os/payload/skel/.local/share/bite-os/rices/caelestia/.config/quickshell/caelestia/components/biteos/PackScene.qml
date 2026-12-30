import QtQuick
import qs.services

Loader {
    id: root
    property string style: BiteStyle.lockStyle
    property bool running: true
    property real sc: 1.0

    active: BiteStyle.packed("lock", root.style)
    sourceComponent: ShaderEffect {
        id: fx
        property vector2d itemSize: Qt.vector2d(width, height)
        property real time: 20 + Math.random() * 60
        property real scale: root.sc
        property color tint: Colours.palette.m3primary
        fragmentShader: BiteStyle.shader("lock", root.style)

        Timer {
            interval: 40
            repeat: true
            running: root.running && fx.visible && !BiteStyle.calm
            onTriggered: fx.time += interval / 1000
        }
    }
}
