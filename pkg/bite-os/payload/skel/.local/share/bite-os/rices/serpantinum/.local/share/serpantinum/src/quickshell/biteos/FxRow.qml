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
    property bool shuffles: false
    signal picked(string value)
    signal shown()
    readonly property bool open: BiteStyle.unfolded === kind
    readonly property string currentText: (options.find(o => o.value === current) || { text: "" }).text

    clickable: true
    innerSpacing: s(12) * fold.amount
    onClicked: BiteStyle.unfolded = open ? "" : kind
    onHighlightTriggered: BiteStyle.unfolded = kind

    searchKeywords: "bite bite-os style effects glitch animation preview " + options.map(o => o.text).join(" ")

    Text {
        text: row.currentText
        font.family: ThemeBackend.fontFamily
        font.pixelSize: row.s(12)
        font.weight: Font.Bold
        color: ThemeBackend.mauve
        Layout.rightMargin: row.s(6)
    }

    ClickButton {
        visible: row.shuffles
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        maxWidth: row.s(130)
        implicitHeight: row.s(32)
        cornerRadius: ThemeBackend.borderRadius
        buttonText: "Random"
        buttonIcon: "󰒝"
        iconFontSize: row.s(14)
        textFontSize: row.s(12)
        accentColor: row.current === "random" ? ThemeBackend.mauve : ThemeBackend.surface1
        textColor: row.current === "random" ? ThemeBackend.base : ThemeBackend.text
        onTriggered: row.picked(row.current === "random" ? BiteStyle.unlockFx : "random")
    }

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

    Text {
        text: "󰅀"
        font.family: ThemeBackend.iconFont
        font.pixelSize: row.s(16)
        color: ThemeBackend.subtext0
        rotation: 180 * fold.amount
        Layout.leftMargin: row.s(4)
    }

    bottomContent: Item {
        id: fold
        property real amount: row.open ? 1 : 0
        Behavior on amount { NumberAnimation { duration: 250; easing.type: Easing.InOutCubic } }
        Layout.fillWidth: true
        implicitHeight: grid.implicitHeight * amount
        visible: amount > 0
        opacity: amount
        clip: amount < 1

        GridLayout {
            id: grid
            width: parent.width
            columns: Math.max(1, Math.min(row.most, Math.floor(width / row.s(160))))
            columnSpacing: row.s(10)
            rowSpacing: row.s(10)

            Repeater {
                model: fold.visible ? row.options : []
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
}
