pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

LazyLoader {
    id: root

    required property ShellScreen screen
    readonly property var script: ["> injecting payload", "> bypassing firewall ........ ok", "> cracking 4096-bit key ..... ok", "> disabling alarms .......... ok", "> spawning root shell ....... ok"]

    property Connections watcher: Connections {
        function onHacked(): void {
            root.activeAsync = true;
        }

        target: BiteStyle
    }

    PanelWindow {
        id: win

        screen: root.screen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "bite-hack"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}

        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true

        Rectangle {
            id: scene

            property int shown: 0
            property bool granted: false

            anchors.fill: parent
            color: Qt.rgba(0, 0.02, 0, 0.88)

            layer.enabled: glitch.active
            layer.effect: glitch.effect

            Component.onCompleted: {
                glitch.burst(1.0, 0);
                play.start();
            }

            GlitchBurst {
                id: glitch
            }

            Column {
                anchors.centerIn: parent
                visible: !scene.granted
                spacing: 8

                Repeater {
                    model: scene.shown

                    Text {
                        required property int index

                        text: root.script[index]
                        textFormat: Text.PlainText
                        color: "#39ff14"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 22
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: scene.granted
                text: "ACCESS GRANTED"
                color: "#eaffea"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 84
                font.bold: true
                font.letterSpacing: 10
            }

            SequentialAnimation {
                id: play

                NumberAnimation {
                    target: scene
                    property: "shown"
                    from: 0
                    to: root.script.length
                    duration: 1100
                }
                ScriptAction {
                    script: {
                        scene.granted = true;
                        glitch.burst(1.0, 0);
                    }
                }
                PauseAnimation {
                    duration: 650
                }
                NumberAnimation {
                    target: scene
                    property: "opacity"
                    to: 0
                    duration: 250
                }
                ScriptAction {
                    script: root.active = false
                }
            }
        }
    }
}
