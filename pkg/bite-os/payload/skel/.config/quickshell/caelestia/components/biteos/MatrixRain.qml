import QtQuick
import Quickshell
import qs.services

Item {
    id: root

    property bool running: true
    property real cell: 20
    property color tint: "#39ff14"
    readonly property string letters: "ｱｲｳｴｵｶｷｸｹｺｻｼｽｾｿﾀﾁﾂﾃﾄﾅﾆﾇﾈﾉﾊﾋﾌﾍﾎﾏﾐﾑﾒﾓﾔﾕﾖﾗﾘﾙﾚﾛﾜﾝ0123456789ABCDEF+*:"

    Grid {
        id: sheet

        columns: 16
        visible: false

        Repeater {
            model: 64

            Text {
                required property int index

                width: root.cell
                height: root.cell
                text: root.letters[index]
                color: "white"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: root.cell * 0.75
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }

    ShaderEffectSource {
        id: sheetTexture

        sourceItem: sheet
        visible: false
    }

    ShaderEffect {
        id: rain

        property vector2d itemSize: Qt.vector2d(width, height)
        property real cell: root.cell
        property real time: 100 + Math.random() * 100
        property color tint: root.tint
        property var glyphs: sheetTexture

        anchors.fill: parent
        fragmentShader: "file://" + Quickshell.shellPath("assets/shaders/biteos/rain.frag.qsb")
    }

    Timer {
        interval: 50
        repeat: true
        running: root.running && root.visible && !BiteStyle.calm
        onTriggered: rain.time += 0.05
    }
}
