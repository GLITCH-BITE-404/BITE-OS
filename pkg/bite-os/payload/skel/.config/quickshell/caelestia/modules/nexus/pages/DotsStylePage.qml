import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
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

        SelectRow {
            id: lockStyleRow

            readonly property var values: ["matrix", "dedsec", "plain"]

            first: true
            label: qsTr("Lock screen")
            subtext: qsTr("Matrix rain, dedsec streams on the edges, or neither")
            menuItems: [
                MenuItem {
                    text: qsTr("Matrix")
                },
                MenuItem {
                    text: qsTr("Dedsec")
                },
                MenuItem {
                    text: qsTr("Plain")
                }
            ]
            active: menuItems[values.indexOf(BiteStyle.lockStyle)]
            onSelected: item => BiteStyle.save("lockStyle", values[menuItems.indexOf(item)])
        }

        SelectRow {
            id: unlockFxRow

            readonly property var values: ["unzip", "crt"]

            label: qsTr("Unlock effect")
            subtext: qsTr("How the screen opens when you log in")
            menuItems: [
                MenuItem {
                    text: qsTr("Unzip")
                },
                MenuItem {
                    text: qsTr("CRT off")
                }
            ]
            active: menuItems[values.indexOf(BiteStyle.unlockFx)]
            onSelected: item => BiteStyle.save("unlockFx", values[menuItems.indexOf(item)])
        }

        SelectRow {
            id: glitchRow

            readonly property var values: ["off", "subtle", "loud"]

            label: qsTr("Glitch")
            subtext: qsTr("The short glitch on notifications and the power menu")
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

        ToggleRow {
            text: qsTr("Hacker mode")
            subtext: qsTr("Logs in, bites the screen, opens the terminals. Also on Super+B")
            checked: BiteStyle.hacker
            onToggled: BiteStyle.toggleHacker()
        }

        SelectRow {
            id: hackShowRow

            readonly property var values: ["popups", "terminals", "off"]

            label: qsTr("While hacker mode is on")
            subtext: qsTr("Breaches, cracked passwords and a laughing skull, at random")
            menuItems: [
                MenuItem {
                    text: qsTr("Popups")
                },
                MenuItem {
                    text: qsTr("In the terminals")
                },
                MenuItem {
                    text: qsTr("Nothing")
                }
            ]
            active: menuItems[values.indexOf(BiteStyle.hackShow)]
            onSelected: item => BiteStyle.save("hackShow", values[menuItems.indexOf(item)])
        }

        ToggleRow {
            last: true
            text: qsTr("Hold power buttons")
            subtext: qsTr("Hold to confirm, so a wrong click can't turn off your PC")
            checked: BiteStyle.holdPower
            onToggled: BiteStyle.save("holdPower", checked)
        }
    }
}
