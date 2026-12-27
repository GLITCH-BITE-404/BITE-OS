pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

LazyLoader {
    id: root

    required property ShellScreen screen

    property Connections watcher: Connections {
        function onHackCover(): void {
            root.active = true;
        }

        function onHackBite(): void {
            root.active = true;
            (root.item as BiteWindow)?.bite();
        }

        function onHackOff(): void {
            root.active = false;
        }

        target: BiteStyle
    }

    component BiteWindow: PanelWindow {
        id: win

        function bite(): void {
            if (!chomp.running)
                chomp.start();
        }

        screen: root.screen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "bite-hack"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.BlankCursor
            hoverEnabled: true
        }

        Timer {
            interval: 30000
            running: true
            onTriggered: root.active = false
        }

        Rectangle {
            id: dark

            anchors.fill: parent
            color: "black"
            visible: false
        }

        Item {
            id: mouth

            readonly property real unit: width / 829
            readonly property real away: height / 2 + 200 * unit
            property real gap: away
            property real jolt: 0

            width: parent.width
            height: parent.height
            visible: chomp.running
            x: jolt * 0.4
            y: jolt

            Rectangle {
                x: -40
                width: parent.width + 80
                y: -parent.height
                height: Math.max(0, upper.y + 207 * mouth.unit - y)
                color: "black"
            }

            Rectangle {
                x: -40
                width: parent.width + 80
                y: lower.y + 612 * mouth.unit
                height: parent.height * 2
                color: "black"
            }

            Image {
                id: lower

                width: parent.width
                height: 854 * mouth.unit
                y: parent.height / 2 - 445 * mouth.unit + mouth.gap
                source: "file://" + Quickshell.shellPath("assets/bite-lower.webp")
                smooth: true
            }

            Image {
                id: upper

                width: parent.width
                height: 854 * mouth.unit
                y: parent.height / 2 - 349 * mouth.unit - mouth.gap
                source: "file://" + Quickshell.shellPath("assets/bite-upper.webp")
                smooth: true
            }
        }

        Rectangle {
            id: flash

            anchors.fill: parent
            color: "white"
            opacity: 0
        }

        SequentialAnimation {
            id: chomp

            NumberAnimation {
                target: mouth
                property: "gap"
                from: mouth.away
                to: mouth.away * 0.48
                duration: 520
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: mouth
                property: "gap"
                to: mouth.away * 0.54
                duration: 130
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                target: mouth
                property: "gap"
                to: 0
                duration: 120
                easing.type: Easing.InCubic
            }
            ScriptAction {
                script: {
                    dark.visible = true;
                    flash.opacity = 0.9;
                    Quickshell.execDetached([`${Quickshell.env("HOME")}/.config/hypr/scripts/glitch-mode.sh`, "reveal"]);
                }
            }
            ParallelAnimation {
                NumberAnimation {
                    target: flash
                    property: "opacity"
                    to: 0
                    duration: 260
                    easing.type: Easing.OutQuad
                }
                SequentialAnimation {
                    NumberAnimation {
                        target: mouth
                        property: "jolt"
                        to: 22
                        duration: 35
                    }
                    NumberAnimation {
                        target: mouth
                        property: "jolt"
                        to: 0
                        duration: 420
                        easing.type: Easing.OutElastic
                    }
                }
            }
            PauseAnimation {
                duration: 160
            }
            ScriptAction {
                script: dark.visible = false
            }
            NumberAnimation {
                target: mouth
                property: "gap"
                to: mouth.away
                duration: 480
                easing.type: Easing.InOutCubic
            }
            ScriptAction {
                script: root.active = false
            }
        }
    }

    BiteWindow {}
}
