import QtQuick
import QtQuick.Layouts
import "../"
import "../reusables"
import "../reusables/guide"

SettingsRow {
    id: row
    property string kind: ""
    property var options: []
    property string current: ""
    property int most: 3
    signal picked(string value)
    signal shown()

    searchKeywords: "bite bite-os style effects glitch animation preview " + options.map(o => o.text).join(" ")

    ClickButton {
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        maxWidth: row.s(130)
        implicitHeight: row.s(32)
        cornerRadius: ThemeBackend.borderRadius
        buttonText: "Show me"
        buttonIcon: "󰐊"
        iconFontSize: row.s(14)
        textFontSize: row.s(12)
        accentColor: ThemeBackend.surface1
        textColor: ThemeBackend.text
        onTriggered: row.shown()
    }

    bottomContent: GridLayout {
        id: grid
        Layout.fillWidth: true
        columns: Math.max(1, Math.min(row.most, Math.floor(width / row.s(160))))
        columnSpacing: row.s(10)
        rowSpacing: row.s(10)

        Repeater {
            model: row.options
            FxTile {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                rootObj: row.rootObj
                kind: row.kind
                value: modelData.value
                label: modelData.text
                selected: row.current === modelData.value
                onPicked: row.picked(modelData.value)
            }
        }

        Repeater {
            model: (grid.columns - row.options.length % grid.columns) % grid.columns
            Item {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
            }
        }
    }
}
