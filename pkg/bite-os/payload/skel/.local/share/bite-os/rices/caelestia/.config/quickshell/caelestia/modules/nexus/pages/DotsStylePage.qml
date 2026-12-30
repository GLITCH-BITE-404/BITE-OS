import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.biteos
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: qsTr("BITE-OS style")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        FxRow {
            first: true
            kind: "lock"
            label: qsTr("Lock screen")
            subtext: qsTr("Hover to see it move. Show me plays it without locking")
            options: [
                {
                    value: "matrix",
                    text: qsTr("Matrix")
                },
                {
                    value: "dedsec",
                    text: qsTr("Dedsec")
                },
                {
                    value: "plain",
                    text: qsTr("Plain")
                }
            ]
            current: BiteStyle.lockStyle
            onPicked: value => BiteStyle.save("lockStyle", value)
            onShown: BiteStyle.showLock()
        }

        FxRow {
            kind: "unlock"
            label: qsTr("Unlock effect")
            subtext: qsTr("How it opens. Needs the Matrix or Dedsec lock screen")
            options: [
                {
                    value: "unzip",
                    text: qsTr("Unzip")
                },
                {
                    value: "crt",
                    text: qsTr("CRT off")
                }
            ]
            current: BiteStyle.unlockFx
            onPicked: value => BiteStyle.save("unlockFx", value)
            onShown: BiteStyle.showLock()
        }

        FxRow {
            kind: "notif"
            label: qsTr("Notifications")
            subtext: qsTr("Show me sends you a test one")
            options: [
                {
                    value: "glitch",
                    text: qsTr("Glitch")
                },
                {
                    value: "bite",
                    text: qsTr("Bite")
                },
                {
                    value: "slice",
                    text: qsTr("Slice")
                },
                {
                    value: "static",
                    text: qsTr("Static")
                },
                {
                    value: "pixel",
                    text: qsTr("Pixel")
                }
            ]
            current: BiteStyle.notifFx
            onPicked: value => BiteStyle.save("notifFx", value)
            onShown: Quickshell.execDetached(["notify-send", "-a", "BITE-OS", "BITE-OS", qsTr("This is how your notifications come in")])
        }

        SelectRow {
            id: speedRow

            readonly property var values: ["slow", "normal", "fast"]

            label: qsTr("Notification speed")
            subtext: qsTr("For everything except the plain glitch")
            menuItems: [
                MenuItem {
                    text: qsTr("Slow")
                },
                MenuItem {
                    text: qsTr("Normal")
                },
                MenuItem {
                    text: qsTr("Fast")
                }
            ]
            active: menuItems[values.indexOf(BiteStyle.fxSpeed)]
            onSelected: item => BiteStyle.save("fxSpeed", values[menuItems.indexOf(item)])
        }

        SelectRow {
            id: glitchRow

            readonly property var values: ["off", "subtle", "loud"]

            label: qsTr("Glitch")
            subtext: qsTr("How strong it is. Off turns off the notification effects too")
            menuItems: [
                MenuItem {
                    text: qsTr("Off")
                },
                MenuItem {
                    text: qsTr("Subtle")
                },
                MenuItem {
                    text: qsTr("Loud")
                }
            ]
            active: menuItems[values.indexOf(BiteStyle.glitch)]
            onSelected: item => BiteStyle.save("glitch", values[menuItems.indexOf(item)])
        }

        NavRow {
            icon: "terminal"
            text: qsTr("Hacker mode")
            subtext: qsTr("Super+B. Colours, cursor, animations and what happens")
            onClicked: root.nState.openSubPage(5)
        }

        ToggleRow {
            last: true
            text: qsTr("Hold power buttons")
            subtext: qsTr("Hold to confirm, so a wrong click can't turn off your PC")
            checked: BiteStyle.holdPower
            onToggled: BiteStyle.save("holdPower", checked)
        }

        FxShots {
            screen: root.nState.screen
            active: root.visible
        }
    }
}
