import QtQuick
import QtQuick.Layouts
import "../"
import "../reusables"
import "../reusables/guide"

SettingsRow {
    id: choice
    property var options: []
    property string current: ""
    property string words: ""
    signal picked(string value)

    searchKeywords: "bite bite-os style effects " + words

    Switch {
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        implicitWidth: choice.s(choice.options.length > 2 ? 270 : 200)
        implicitHeight: choice.s(32)
        cornerRadius: ThemeBackend.borderRadius
        fontPixelSize: choice.s(11)
        options: choice.options.map(o => o.text)
        currentIndex: Math.max(0, choice.options.findIndex(o => o.value === choice.current))
        accentColor: ThemeBackend.mauve
        baseColor: ThemeBackend.surface1
        textColor: ThemeBackend.text
        activeTextColor: ThemeBackend.crust
        onValueChanged: function(index, value) {
            const v = choice.options[index].value;
            if (v !== choice.current) choice.picked(v);
        }
    }
}
