import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: qsTr("Hacker mode")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        ToggleRow {
            first: true
            last: true
            text: qsTr("Hacker mode")
            subtext: qsTr("Same as Super+B. Colours and cursor change the next time you turn it on")
            checked: BiteStyle.hacker
            onToggled: BiteStyle.toggleHacker()
        }

        SectionHeader {
            text: qsTr("Looks")
        }

        SelectRow {
            id: hackColorRow

            readonly property var values: ["yellow", "red", "green", "blue", "pink", "white", "mix", "theme"]

            first: true
            label: qsTr("Colours")
            subtext: qsTr("For the terminals, their borders and the popups")
            menuItems: [
                MenuItem {
                    text: qsTr("Yellow and black")
                },
                MenuItem {
                    text: qsTr("Red")
                },
                MenuItem {
                    text: qsTr("Green")
                },
                MenuItem {
                    text: qsTr("Blue")
                },
                MenuItem {
                    text: qsTr("Pink")
                },
                MenuItem {
                    text: qsTr("White")
                },
                MenuItem {
                    text: qsTr("A different one each")
                },
                MenuItem {
                    text: qsTr("My theme")
                }
            ]
            active: menuItems[values.indexOf(BiteStyle.hackColor)]
            onSelected: item => BiteStyle.save("hackColor", values[menuItems.indexOf(item)])
        }

        SelectRow {
            id: hackCursorRow

            readonly property var values: ["match", "cycle", "off"]

            label: qsTr("Cursor")
            subtext: qsTr("Match the colours, or keep changing by itself")
            menuItems: [
                MenuItem {
                    text: qsTr("Match")
                },
                MenuItem {
                    text: qsTr("Keeps changing")
                },
                MenuItem {
                    text: qsTr("Leave mine alone")
                }
            ]
            active: menuItems[values.indexOf(BiteStyle.hackCursor)]
            onSelected: item => BiteStyle.save("hackCursor", values[menuItems.indexOf(item)])
        }

        SelectRow {
            id: hackGlassRow

            readonly property var values: ["bit", "solid", "lot"]

            last: true
            label: qsTr("See-through terminals")
            subtext: qsTr("How much of the wallpaper shows behind them")
            menuItems: [
                MenuItem {
                    text: qsTr("A bit")
                },
                MenuItem {
                    text: qsTr("Not at all")
                },
                MenuItem {
                    text: qsTr("A lot")
                }
            ]
            active: menuItems[values.indexOf(BiteStyle.hackGlass)]
            onSelected: item => BiteStyle.save("hackGlass", values[menuItems.indexOf(item)])
        }

        SectionHeader {
            text: qsTr("What happens")
        }

        SelectRow {
            id: hackShowRow

            readonly property var values: ["popups", "terminals", "off"]

            first: true
            label: qsTr("Where stuff happens")
            subtext: qsTr("Breaches, cracked passwords and animations, at random")
            menuItems: [
                MenuItem {
                    text: qsTr("Popups")
                },
                MenuItem {
                    text: qsTr("In the terminals")
                },
                MenuItem {
                    text: qsTr("Nowhere")
                }
            ]
            active: menuItems[values.indexOf(BiteStyle.hackShow)]
            onSelected: item => BiteStyle.save("hackShow", values[menuItems.indexOf(item)])
        }

        SelectRow {
            id: hackAnimRow

            readonly property var values: ["random", "mask", "laugh", "spin", "crowd", "heads", "globe"]

            label: qsTr("Animation")
            subtext: qsTr("The ASCII one that laughs at you")
            menuItems: [
                MenuItem {
                    text: qsTr("Surprise me")
                },
                MenuItem {
                    text: qsTr("DedSec mask")
                },
                MenuItem {
                    text: qsTr("Laughing skull")
                },
                MenuItem {
                    text: qsTr("Spinning skull")
                },
                MenuItem {
                    text: qsTr("Wall of skulls")
                },
                MenuItem {
                    text: qsTr("Laughing heads")
                },
                MenuItem {
                    text: qsTr("Globe from the 80s")
                }
            ]
            active: menuItems[values.indexOf(BiteStyle.hackAnim)]
            onSelected: item => BiteStyle.save("hackAnim", values[menuItems.indexOf(item)])
        }

        SelectRow {
            id: hackPaceRow

            readonly property var values: ["normal", "calm", "crazy"]

            last: true
            label: qsTr("How often")
            subtext: qsTr("Crazy opens a lot of popups")
            menuItems: [
                MenuItem {
                    text: qsTr("Normal")
                },
                MenuItem {
                    text: qsTr("Calm")
                },
                MenuItem {
                    text: qsTr("Crazy")
                }
            ]
            active: menuItems[values.indexOf(BiteStyle.hackPace)]
            onSelected: item => BiteStyle.save("hackPace", values[menuItems.indexOf(item)])
        }

        SectionHeader {
            text: qsTr("Start")
        }

        SelectRow {
            id: hackIntroRow

            readonly property var values: ["full", "bite"]

            first: true
            last: true
            label: qsTr("Start with")
            subtext: qsTr("Any key skips the login too")
            menuItems: [
                MenuItem {
                    text: qsTr("Login, then the bite")
                },
                MenuItem {
                    text: qsTr("Just the bite")
                }
            ]
            active: menuItems[values.indexOf(BiteStyle.hackIntro)]
            onSelected: item => BiteStyle.save("hackIntro", values[menuItems.indexOf(item)])
        }
    }
}
