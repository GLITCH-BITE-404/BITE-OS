import QtQuick
import QtQuick.Layouts
import Quickshell
import "../"
import "../reusables"
import "../reusables/guide"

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

    FxShots {
        rootObj: styleTabRoot.rootObj
        active: styleTabRoot.visible
    }

    GuideScrollView {
        rootObj: styleTabRoot.rootObj

        SettingsBlob {
            StyleChoice {
                rootObj: styleTabRoot.rootObj
                icon: "󰉁"
                title: "Intensity"
                description: "How strong the effects are. Off turns off popups and notifications too"
                words: "glitch loud subtle"
                options: [{ value: "off", text: "Off" }, { value: "subtle", text: "Subtle" }, { value: "loud", text: "Loud" }]
                current: BiteStyle.glitch
                onPicked: (v) => BiteStyle.save("glitch", v)
            }

            StyleChoice {
                rootObj: styleTabRoot.rootObj
                icon: "󰓅"
                title: "Speed"
                description: "How fast popups and notifications play"
                words: "slow fast animation"
                options: [{ value: "slow", text: "Slow" }, { value: "normal", text: "Normal" }, { value: "fast", text: "Fast" }]
                current: BiteStyle.fxSpeed
                onPicked: (v) => BiteStyle.save("fxSpeed", v)
            }

            StyleChoice {
                rootObj: styleTabRoot.rootObj
                icon: "󰌪"
                title: "Calm on power saver"
                description: "Matrix rain and visualizers stand still while power saver is on"
                words: "battery"
                options: [{ value: "on", text: "On" }, { value: "off", text: "Off" }]
                current: BiteStyle.calmSaver ? "on" : "off"
                onPicked: (v) => BiteStyle.save("calmSaver", v === "on")
            }
        }

        FxRow {
            rootObj: styleTabRoot.rootObj
            kind: "notif"
            icon: "󰂚"
            title: "Notification effect"
            description: "How notifications come in"
            most: 4
            options: [{ value: "bite", text: "Bite" }, { value: "slice", text: "Slice" }, { value: "static", text: "Static" }, { value: "pixel", text: "Pixel" }]
            current: BiteStyle.notifFx
            onPicked: (v) => BiteStyle.save("notifFx", v)
            onShown: Quickshell.execDetached(["notify-send", "-a", "BITE-OS", "BITE-OS", "This is how your notifications come in"])
        }

        FxRow {
            rootObj: styleTabRoot.rootObj
            kind: "popupFx"
            icon: "󱐋"
            title: "Popup effect"
            description: "What flies off a popup when it opens"
            most: 3
            options: [{ value: "blast", text: "Blast" }, { value: "scan", text: "Scan" }, { value: "hex", text: "Hex" }]
            current: BiteStyle.popupFx
            onPicked: (v) => BiteStyle.save("popupFx", v)
            onShown: BiteStyle.showPopup()
        }

        FxRow {
            rootObj: styleTabRoot.rootObj
            kind: "popupAnim"
            icon: "󰖲"
            title: "Popup animation"
            description: "How popups move when they open"
            most: 3
            options: [{ value: "default", text: "Default" }, { value: "drop", text: "Drop" }, { value: "zoom", text: "Zoom" }, { value: "flip", text: "Flip" }, { value: "unfold", text: "Unfold" }, { value: "swing", text: "Swing" }]
            current: BiteStyle.popupAnim
            onPicked: (v) => BiteStyle.save("popupAnim", v)
            onShown: BiteStyle.showPopup()
        }

        FxRow {
            rootObj: styleTabRoot.rootObj
            kind: "lock"
            icon: "󰌾"
            title: "Lock screen style"
            description: "Show me plays it without locking"
            most: 3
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
            icon: "󰌿"
            title: "Unlock effect"
            description: "How the lock screen opens. Needs Dedsec or Matrix"
            most: 3
            options: [{ value: "unzip", text: "Unzip" }, { value: "crt", text: "CRT off" }]
            current: BiteStyle.unlockFx
            onPicked: (v) => BiteStyle.save("unlockFx", v)
            onShown: BiteStyle.showLock()
        }
    }
}
