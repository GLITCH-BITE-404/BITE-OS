pragma ComponentBehavior: Bound

import "center"
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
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

    component Panel: StyledRect {
        property alias icon: glyph.text

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Tokens.rounding.extraLarge
        color: Qt.alpha(Colours.palette.m3surfaceContainer, Colours.transparency.enabled ? 0.55 : 0.92)
        border.width: 1
        border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.40)

        MaterialIcon {
            id: glyph

            anchors.centerIn: parent
            color: Colours.palette.m3outlineVariant
            fontStyle: Tokens.font.icon.builders.extraLarge.scale(2).build()
        }
    }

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

        target: "lookShot"
    }

    Connections {
        function onShowLock(): void {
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
            duration: 640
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
            readonly property real cardHeight: screen.height * Tokens.sizes.lock.heightMult
            readonly property real centerScale: Math.min(1, screen.height / 1440)
            readonly property int centerWidth: Tokens.sizes.lock.centerWidth * centerScale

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

            StyledRect {
                anchors.centerIn: parent
                width: win.cardHeight * Tokens.sizes.lock.ratio
                height: win.cardHeight
                radius: Tokens.rounding.extraLarge * 1.5
                color: Qt.alpha(Colours.palette.m3surface, Colours.transparency.enabled ? 0.55 : 0.88)
                border.width: 1
                border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.35)

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Tokens.padding.extraLargeIncreased / 2
                    spacing: Tokens.spacing.largeIncreased * 2

                    ColumnLayout {
                        Layout.preferredWidth: 1
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.medium

                        Panel {
                            icon: "partly_cloudy_day"
                        }

                        Panel {
                            icon: "terminal"
                        }

                        Panel {
                            icon: "music_note"
                        }
                    }

                    ColumnLayout {
                        Layout.preferredWidth: win.centerWidth
                        Layout.fillWidth: false
                        Layout.fillHeight: true
                        spacing: Tokens.spacing.largeIncreased

                        Clock {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: Tokens.padding.large
                            centerScale: win.centerScale
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: Time.format("dddd • d MMM").toUpperCase()
                            font: Tokens.font.title.builders.medium.weight(Font.DemiBold).build()
                        }

                        StyledRect {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: Tokens.spacing.extraLarge
                            Layout.bottomMargin: Tokens.spacing.large
                            implicitWidth: win.centerWidth / 2
                            implicitHeight: implicitWidth
                            radius: width / 2
                            color: Colours.palette.m3primaryContainer

                            MaterialIcon {
                                anchors.centerIn: parent
                                text: "person"
                                color: Colours.palette.m3onPrimaryContainer
                                fontStyle: Tokens.font.icon.builders.extraLarge.scale(3).build()
                            }
                        }

                        PasswordInput {
                            Layout.alignment: Qt.AlignHCenter
                            centerScale: Math.max(0.8, win.centerScale)
                            centerWidth: win.centerWidth
                            lock: win.fakeLock
                        }

                        Item {
                            Layout.fillHeight: true
                        }
                    }

                    ColumnLayout {
                        Layout.preferredWidth: 1
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.medium

                        Resources {
                            Layout.fillWidth: true
                        }

                        Panel {
                            icon: "notifications"
                        }
                    }
                }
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
