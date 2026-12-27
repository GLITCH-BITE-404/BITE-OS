import QtQuick

Rectangle {
    id: root

    property string title
    property color tint: "#39ff14"
    default property alias content: body.data

    color: Qt.rgba(0, 0.04, 0.01, 0.72)
    border.width: 1
    border.color: Qt.alpha(tint, 0.45)
    clip: true

    Rectangle {
        id: bar

        anchors.left: parent.left
        anchors.right: parent.right
        height: 24
        color: Qt.alpha(root.tint, 0.16)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            x: 10
            text: root.title
            color: root.tint
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
            font.bold: true
        }
    }

    Item {
        id: body

        anchors.fill: parent
        anchors.topMargin: bar.height + 8
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        anchors.bottomMargin: 8
        clip: true
    }
}
