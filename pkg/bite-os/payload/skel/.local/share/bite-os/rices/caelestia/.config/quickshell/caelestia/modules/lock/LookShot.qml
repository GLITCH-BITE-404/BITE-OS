pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.components.biteos
import qs.services

Scope {
    id: root

    required property Pam pam
    property bool open: false
    property bool demoing: false
    property bool leaving: false

    IpcHandler {
        function pose(kind: string): void {
            demo.stop();
            root.demoing = false;
            root.leaving = false;
            root.open = true;
            closer.restart();
        }

        function hide(): void {
            root.open = false;
        }

        function hush(on: bool): void {
            BiteStyle.hush = on;
            if (on)
                loud.restart();
            else
                loud.stop();
        }

        target: "lookShot"
    }

    Timer {
        id: loud

        interval: 60000
        onTriggered: BiteStyle.hush = false
    }

    Connections {
        function onShowLock(): void {
            BiteStyle.reroll();
            root.leaving = false;
            root.demoing = true;
            root.open = true;
            closer.restart();
            demo.restart();
        }

        target: BiteStyle
    }

    SequentialAnimation {
        id: demo

        PauseAnimation {
            duration: 2400
        }
        PropertyAction {
            target: root
            property: "leaving"
            value: true
        }
        PauseAnimation {
            duration: (BiteStyle.unlockFx === "plain" ? 400 : BiteStyle.unlockTime) + 80
        }
        PropertyAction {
            target: root
            properties: "open,leaving,demoing"
            value: false
        }
    }

    Timer {
        id: closer

        interval: 8000
        onTriggered: root.open = false
    }

    LazyLoader {
        active: root.open

        PanelWindow {
            id: win

            readonly property QtObject fakeLock: QtObject {
                readonly property Pam pam: root.pam
                readonly property bool unlocking: false
                readonly property var screen: win.screen
            }

            screen: Quickshell.screens.find(s => s.name === Hypr.focusedMonitor?.name) ?? Quickshell.screens[0]
            color: "black"
            contentItem.Config.screen: screen.name
            contentItem.Tokens.screen: screen.name

            WlrLayershell.namespace: "bite-look-shot"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore

            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true

            ScreencopyView {
                anchors.fill: parent
                captureSource: win.screen

                layer.enabled: true
                layer.effect: MultiEffect {
                    autoPaddingEnabled: false
                    blurEnabled: true
                    blur: 1
                    blurMax: 128
                    blurMultiplier: 2.4
                    saturation: -0.35
                    brightness: -0.15
                    contrast: -0.05
                }
            }

            Rectangle {
                anchors.fill: parent
                color: "#000000"
                opacity: 0.45
            }

            MatrixRain {
                anchors.fill: parent
                visible: BiteStyle.lockStyle === "matrix"
                opacity: 0.6
            }

            PackScene {
                anchors.fill: parent
            }

            LockPose {
                anchors.fill: parent
                lock: win.fakeLock
                real: root.demoing
            }

            Loader {
                anchors.fill: parent
                active: root.demoing
                sourceComponent: LockLayer {
                    unlocking: root.leaving
                }
            }
        }
    }
}
