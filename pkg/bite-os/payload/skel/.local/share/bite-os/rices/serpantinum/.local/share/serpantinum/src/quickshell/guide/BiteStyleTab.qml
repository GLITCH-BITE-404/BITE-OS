import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../"
import "../reusables"

Item {
    id: styleTabRoot
    required property var rootObj
    required property int tabIndex

    anchors.fill: parent
    visible: rootObj.currentTab === tabIndex
    opacity: visible ? 1.0 : 0.0
    property real slideY: visible ? 0 : rootObj.s(10)

    Behavior on slideY { NumberAnimation { duration: 250; easing.type: Easing.OutQuart } }
    transform: Translate { y: slideY }
    Behavior on opacity { NumberAnimation { duration: 250 } }

    component Hint: Text {
        Layout.fillWidth: true
        Layout.bottomMargin: 6
        wrapMode: Text.WordWrap
        font.family: ThemeBackend.fontFamily
        color: ThemeBackend.overlay2
    }

    Flickable {
        anchors.fill: parent
        contentHeight: styleCol.implicitHeight + rootObj.s(20)
        clip: true
        boundsBehavior: Flickable.StopAtBounds

    ColumnLayout {
        id: styleCol
        width: parent.width
        spacing: rootObj.s(8)

        Text {
            text: "BITE-OS Style"
            font.family: ThemeBackend.fontFamily
            font.weight: Font.Bold
            font.pixelSize: rootObj.s(22)
            color: ThemeBackend.text
        }

        Text {
            Layout.bottomMargin: rootObj.s(8)
            text: "// the system bit you"
            font.family: ThemeBackend.fontFamily
            font.pixelSize: rootObj.s(11)
            color: ThemeBackend.subtext0
        }

        StyleChoice {
            rootObj: styleTabRoot.rootObj
            label: "Intensity"
            options: [{ value: "off", text: "Off" }, { value: "subtle", text: "Subtle" }, { value: "loud", text: "Loud" }]
            current: BiteStyle.glitch
            onPicked: (v) => BiteStyle.save("glitch", v)
        }
        Hint { font.pixelSize: rootObj.s(11); text: "Master switch for every effect below. Loud = bigger and longer." }

        StyleChoice {
            rootObj: styleTabRoot.rootObj
            label: "Calm on saver"
            options: [{ value: "on", text: "On" }, { value: "off", text: "Off" }]
            current: BiteStyle.calmSaver ? "on" : "off"
            onPicked: (v) => BiteStyle.save("calmSaver", v === "on")
        }
        Hint { font.pixelSize: rootObj.s(11); text: "On power saver, matrix rain and visualizer widgets freeze into a still frame so popups stay smooth. They come back to life when you leave power saver." }

        StyleChoice {
            rootObj: styleTabRoot.rootObj
            label: "Speed"
            options: [{ value: "slow", text: "Slow" }, { value: "normal", text: "Normal" }, { value: "fast", text: "Fast" }]
            current: BiteStyle.fxSpeed
            onPicked: (v) => BiteStyle.save("fxSpeed", v)
        }
        Hint {
            font.pixelSize: rootObj.s(11)
            text: BiteStyle.glitchOn ? "For the popups and notifications. Hover a picture to see it move, Show me plays it for real." : "Intensity is off, so popups and notifications don't play anything."
        }

        FxRow {
            rootObj: styleTabRoot.rootObj
            kind: "notif"
            label: "Notifications"
            hint: "sends you a test one"
            options: [{ value: "bite", text: "Bite" }, { value: "slice", text: "Slice" }, { value: "static", text: "Static" }, { value: "pixel", text: "Pixel" }]
            current: BiteStyle.notifFx
            onPicked: (v) => BiteStyle.save("notifFx", v)
            onShown: Quickshell.execDetached(["notify-send", "-a", "BITE-OS", "BITE-OS", "This is how your notifications come in"])
        }

        FxRow {
            rootObj: styleTabRoot.rootObj
            kind: "popupFx"
            label: "Popup effect"
            hint: "plays on this window"
            options: [{ value: "blast", text: "Blast" }, { value: "scan", text: "Scan" }, { value: "hex", text: "Hex" }]
            current: BiteStyle.popupFx
            onPicked: (v) => BiteStyle.save("popupFx", v)
            onShown: BiteStyle.showPopup()
        }

        FxRow {
            rootObj: styleTabRoot.rootObj
            kind: "popupAnim"
            label: "Popup animation"
            hint: "how popups open"
            options: [{ value: "default", text: "Default" }, { value: "drop", text: "Drop" }, { value: "zoom", text: "Zoom" }, { value: "flip", text: "Flip" }, { value: "unfold", text: "Unfold" }, { value: "swing", text: "Swing" }]
            current: BiteStyle.popupAnim
            onPicked: (v) => BiteStyle.save("popupAnim", v)
            onShown: BiteStyle.showPopup()
        }

        FxRow {
            rootObj: styleTabRoot.rootObj
            kind: "lock"
            label: "Lock screen"
            hint: "shows it for a moment, without locking"
            options: [{ value: "plain", text: "Plain" }, { value: "dedsec", text: "Dedsec" }, { value: "matrix", text: "Matrix" }]
            current: BiteStyle.lockLayer ? BiteStyle.lockStyle : "plain"
            onPicked: (v) => {
                BiteStyle.save("lockLayer", v !== "plain");
                if (v !== "plain") BiteStyle.save("lockStyle", v);
            }
            onShown: BiteStyle.showLock()
        }

        FxRow {
            rootObj: styleTabRoot.rootObj
            kind: "unlock"
            label: "Unlock"
            hint: "needs the Dedsec or Matrix lock screen"
            options: [{ value: "unzip", text: "Unzip" }, { value: "crt", text: "CRT off" }]
            current: BiteStyle.unlockFx
            onPicked: (v) => BiteStyle.save("unlockFx", v)
            onShown: BiteStyle.showLock()
        }
    }
    }
}
