import QtQuick
import QtQuick.Layouts
import "../"

ColumnLayout {
    id: row
    required property var rootObj
    property string kind: ""
    property string label: ""
    property string hint: ""
    property var options: []
    property string current: ""
    property int columns: 4
    signal picked(string value)
    signal shown()

    Layout.fillWidth: true
    Layout.topMargin: rootObj.s(10)
    spacing: rootObj.s(6)

    RowLayout {
        Layout.fillWidth: true
        spacing: row.rootObj.s(10)

        Text {
            text: row.label
            font.family: ThemeBackend.fontFamily
            font.pixelSize: row.rootObj.s(13)
            font.bold: true
            color: ThemeBackend.text
        }
        Text {
            Layout.fillWidth: true
            text: row.hint
            elide: Text.ElideRight
            font.family: ThemeBackend.fontFamily
            font.pixelSize: row.rootObj.s(11)
            color: ThemeBackend.overlay2
        }
        Rectangle {
            Layout.preferredWidth: showText.implicitWidth + row.rootObj.s(24)
            Layout.preferredHeight: row.rootObj.s(28)
            radius: ThemeBackend.borderRadius
            color: showMouse.containsMouse ? ThemeBackend.mauve : ThemeBackend.surface0
            Behavior on color { ColorAnimation { duration: 120 } }
            Text {
                id: showText
                anchors.centerIn: parent
                text: "Show me"
                font.family: ThemeBackend.fontFamily
                font.pixelSize: row.rootObj.s(11)
                color: showMouse.containsMouse ? ThemeBackend.crust : ThemeBackend.mauve
            }
            MouseArea {
                id: showMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: row.shown()
            }
        }
    }

    Grid {
        id: grid
        Layout.fillWidth: true
        columns: row.columns
        spacing: row.rootObj.s(8)
        Repeater {
            model: row.options
            FxTile {
                required property var modelData
                rootObj: row.rootObj
                width: Math.floor((row.width - grid.spacing * (row.columns - 1)) / row.columns)
                kind: row.kind
                value: modelData.value
                label: modelData.text
                selected: row.current === modelData.value
                onPicked: row.picked(modelData.value)
            }
        }
    }
}
