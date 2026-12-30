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

    onVisibleChanged: {
        if (visible)
            BiteStyle.checkPack();
    }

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
            ].concat(BiteStyle.extras("lock"))
            current: BiteStyle.lockStyle
            onPicked: value => BiteStyle.save("lockStyle", value)
            onShown: BiteStyle.showLock()
        }

        FxRow {
            kind: "unlock"
            label: qsTr("Unlock effect")
            subtext: qsTr("How it opens. Not used with the plain lock screen")
            options: [
                {
                    value: "plain",
                    text: qsTr("Default")
                },
                {
                    value: "random",
                    text: qsTr("Random")
                },
                {
                    value: "shatter",
                    text: qsTr("Shatter")
                },
                {
                    value: "crt",
                    text: qsTr("CRT off")
                }
            ].concat(BiteStyle.extras("unlock"))
            current: BiteStyle.unlockSet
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
            ].concat(BiteStyle.extras("notif"))
            current: BiteStyle.notifFx
            onPicked: value => BiteStyle.save("notifFx", value)
            onShown: Quickshell.execDetached(["notify-send", "-a", "BITE-OS", "BITE-OS", qsTr("This is how your notifications come in")])
        }

        SelectRow {
            id: speedRow

            readonly property var values: ["slow", "normal", "fast"]

            label: qsTr("Speed")
            subtext: qsTr("For unlocking and notifications, except the plain glitch")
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
            icon: BiteStyle.packOn ? "delete" : "download"
            text: BiteStyle.packOn ? qsTr("Remove the extra effects") : qsTr("More effects")
            subtext: BiteStyle.packOn ? qsTr("The bitefx pack is installed. This puts the normal effects back") : qsTr("Teeth, claws, neurons, a storm and more. An optional pack from bite-toys")
            onClicked: BiteStyle.togglePack()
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
