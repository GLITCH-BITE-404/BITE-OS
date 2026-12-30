pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.services

StyledRect {
    id: tile

    property string kind
    property string value
    property string label
    property bool selected
    readonly property bool playing: BiteStyle.preview === tile

    signal picked

    function play(): void {
        if (!visible || !scene.item)
            return;
        BiteStyle.preview = tile;
        scene.item.play();
        rest.restart();
    }

    function stop(): void {
        rest.stop();
        if (playing)
            BiteStyle.preview = null;
    }

    implicitHeight: stage.height + name.implicitHeight + Tokens.padding.small * 3
    radius: Tokens.rounding.large
    color: selected ? Colours.palette.m3secondaryContainer : Colours.tPalette.m3surfaceContainerHigh

    onVisibleChanged: {
        if (!visible)
            stop();
    }

    Component.onDestruction: stop()

    Timer {
        id: rest

        interval: 1900 * Math.max(1, BiteStyle.pace)
        onTriggered: {
            if (hover.hovered)
                tile.play();
            else
                tile.stop();
        }
    }

    HoverHandler {
        id: hover

        onHoveredChanged: {
            if (hovered)
                tile.play();
        }
    }

    StyledClippingRect {
        id: stage

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Tokens.padding.small
        height: Math.round(width * 9 / 16)
        radius: Tokens.rounding.medium
        color: Colours.palette.m3surfaceContainerLowest

        Loader {
            id: scene

            anchors.fill: parent
            active: tile.visible
            sourceComponent: ({
                    notif: notifScene,
                    lock: lockScene,
                    unlock: unlockScene
                })[tile.kind] ?? null
        }
    }

    StyledText {
        id: name

        anchors.bottom: parent.bottom
        anchors.bottomMargin: Tokens.padding.small
        anchors.horizontalCenter: parent.horizontalCenter
        text: tile.label
        color: tile.selected ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurface
        font: Tokens.font.label.small
    }

    StateLayer {
        onClicked: {
            tile.picked();
            tile.play();
        }
    }

    component Bar: Rectangle {
        radius: height / 2
        color: Colours.palette.m3outline
    }

    component Card: Rectangle {
        id: card

        radius: 6
        color: Colours.palette.m3surfaceContainerHighest

        Bar {
            x: card.width * 0.08
            y: card.height * 0.2
            width: card.width * 0.5
            height: card.height * 0.1
            color: Colours.palette.m3onSurface
        }

        Bar {
            x: card.width * 0.08
            y: card.height * 0.44
            width: card.width * 0.78
            height: card.height * 0.08
        }

        Bar {
            x: card.width * 0.08
            y: card.height * 0.63
            width: card.width * 0.64
            height: card.height * 0.08
        }
    }

    component MiniClock: StyledText {
        anchors.centerIn: parent
        text: Time.format("hh:mm")
        color: Colours.palette.m3primary
        font.pixelSize: parent.height * 0.26
        font.bold: true
    }

    Component {
        id: notifScene

        Item {
            function play(): void {
                fx.enter();
            }

            Card {
                id: card

                anchors.centerIn: parent
                width: parent.width * 0.8
                height: parent.height * 0.5
                layer.enabled: fx.active
                layer.effect: fx.effect

                BiteNotifFx {
                    id: fx

                    target: card
                    style: tile.value
                }
            }
        }
    }

    Component {
        id: lockScene

        Item {
            id: lockBox

            property bool warm: true

            function play(): void {
            }

            Timer {
                interval: 1600
                running: true
                onTriggered: lockBox.warm = false
            }

            MatrixRain {
                anchors.fill: parent
                visible: tile.value === "matrix"
                running: tile.playing || lockBox.warm
                cell: 9
                opacity: 0.6
            }

            MiniClock {}

            LockLayer {
                style: tile.value
                sc: 0.42
                paused: !tile.playing && !lockBox.warm
            }
        }
    }

    Component {
        id: unlockScene

        Item {
            id: unlockBox

            property bool gone

            function play(): void {
                layer.unlocking = false;
                gone = false;
                seq.restart();
            }

            SequentialAnimation {
                id: seq

                PauseAnimation {
                    duration: 450
                }
                PropertyAction {
                    target: layer
                    property: "unlocking"
                    value: true
                }
                PauseAnimation {
                    duration: 560
                }
                PropertyAction {
                    target: unlockBox
                    property: "gone"
                    value: true
                }
                PropertyAction {
                    target: layer
                    property: "unlocking"
                    value: false
                }
            }

            Card {
                anchors.centerIn: parent
                width: parent.width * 0.62
                height: parent.height * 0.66
                visible: unlockBox.gone
            }

            Item {
                anchors.fill: parent
                visible: !unlockBox.gone

                MiniClock {}

                LockLayer {
                    id: layer

                    style: "dedsec"
                    unlockFx: tile.value
                    sc: 0.42
                    paused: !tile.playing
                }
            }
        }
    }
}
