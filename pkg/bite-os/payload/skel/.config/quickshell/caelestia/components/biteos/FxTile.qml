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
    property string rolled: "crt"
    readonly property bool playing: BiteStyle.preview === tile
    readonly property var shots: BiteStyle.shots
    readonly property bool ready: !!shots.desk
    property bool moving

    signal picked

    function play(): void {
        if (!visible || !scene.item)
            return;
        if (BiteStyle.preview && BiteStyle.preview !== tile)
            BiteStyle.preview.stop();
        BiteStyle.preview = tile;
        clock.hold();
    }

    function stop(): void {
        if (!playing)
            return;
        moving = false;
        BiteStyle.preview = null;
        if (scene.item)
            scene.item.end();
    }

    implicitHeight: stage.height + name.implicitHeight + Tokens.padding.small * 3
    radius: Tokens.rounding.large
    color: selected ? Colours.palette.m3secondaryContainer : Colours.tPalette.m3surfaceContainerHigh

    onVisibleChanged: {
        if (!visible)
            stop();
    }
    Component.onDestruction: stop()

    FrameAnimation {
        id: clock

        property int smooth
        property real held
        property real ran
        property int again

        function hold(): void {
            again = 0;
            rewind();
        }

        function rewind(): void {
            smooth = 0;
            held = 0;
            ran = 0;
            tile.moving = false;
            scene.item.arm();
        }

        running: tile.playing
        onTriggered: {
            if (!tile.moving) {
                held += frameTime;
                smooth = frameTime < 0.04 ? smooth + 1 : 0;
                if (!tile.ready && held > 4) {
                    tile.stop();
                    return;
                }
                if (!tile.ready || (held < 1.5 && (held < 0.12 || smooth < 4)))
                    return;
                tile.moving = true;
                scene.item.go();
                return;
            }
            ran += frameTime;
            if (frameTime > 0.1 && ran < 1 && again < 2) {
                again++;
                rewind();
            } else if (ran > 1.7 * Math.max(1, BiteStyle.pace)) {
                if (hover.hovered)
                    hold();
                else
                    tile.stop();
            }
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
            active: tile.visible && stage.width > 0
            asynchronous: true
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

    component Shot: Image {
        property string of

        source: tile.shots[of]?.url ?? ""
        smooth: true
        mipmap: true
    }

    Component {
        id: notifScene

        Item {
            id: box

            readonly property real cornerW: tile.shots.cornerW ?? 400
            readonly property real k: width / (cornerW * 1.2)

            function arm(): void {
                fx.arm();
            }

            function go(): void {
                fx.enter();
            }

            function end(): void {
                fx.finishNow();
            }

            Shot {
                of: "desk"
                x: box.width - width
                width: (tile.shots.sw ?? 1920) * box.k
                height: (tile.shots.sh ?? 1080) * box.k
            }

            Shot {
                id: corner

                of: "corner"
                x: box.width - width
                width: box.cornerW * box.k
                height: (tile.shots.cornerH ?? 90) * box.k
            }

            Item {
                id: card

                x: corner.x + (tile.shots.cardX ?? 0) * box.k
                y: (tile.shots.cardY ?? 0) * box.k
                width: (tile.shots.cardW ?? 0) * box.k
                height: (tile.shots.cardH ?? 0) * box.k
                layer.enabled: fx.active
                layer.effect: fx.effect

                Shot {
                    of: "card"
                    anchors.fill: parent
                }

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
            id: box

            property bool warm: true

            function arm(): void {
            }

            function go(): void {
            }

            function end(): void {
            }

            Timer {
                interval: 1600
                running: tile.ready
                onTriggered: box.warm = false
            }

            Shot {
                of: "lock"
                anchors.fill: parent
            }

            MatrixRain {
                anchors.fill: parent
                visible: tile.ready && tile.value === "matrix"
                running: tile.playing || box.warm
                cell: 7
                opacity: 0.6
            }

            PackScene {
                anchors.fill: parent
                visible: tile.ready
                style: tile.value
                running: tile.playing || box.warm
                sc: 0.34
            }

            LockLayer {
                visible: tile.ready && tile.value !== "plain"
                style: tile.value
                sc: 0.34
                paused: !tile.playing && !box.warm
            }
        }
    }

    Component {
        id: unlockScene

        Item {
            id: box

            property bool gone

            function arm(): void {
                seq.stop();
                layer.unlocking = false;
                gone = false;
            }

            function go(): void {
                seq.restart();
            }

            function end(): void {
                arm();
                tile.rolled = BiteStyle.rollUnlock(tile.rolled);
            }

            SequentialAnimation {
                id: seq

                PauseAnimation {
                    duration: 200
                }
                PropertyAction {
                    target: layer
                    property: "unlocking"
                    value: true
                }
                PauseAnimation {
                    duration: BiteStyle.unlockTime
                }
                PropertyAction {
                    target: box
                    property: "gone"
                    value: true
                }
                PropertyAction {
                    target: layer
                    property: "unlocking"
                    value: false
                }
            }

            Shot {
                id: deskShot

                of: "desk"
                anchors.fill: parent
            }

            Item {
                anchors.fill: parent
                visible: !box.gone
                opacity: tile.value === "plain" && layer.unlocking ? 0 : 1
                scale: tile.value === "plain" && layer.unlocking ? 0.85 : 1

                Behavior on opacity {
                    enabled: layer.unlocking

                    Anim {}
                }

                Behavior on scale {
                    enabled: layer.unlocking

                    Anim {}
                }

                Shot {
                    of: "lock"
                    anchors.fill: parent
                }

                LockLayer {
                    id: layer

                    visible: tile.ready
                    style: "dedsec"
                    unlockFx: tile.value === "random" ? tile.rolled : tile.value
                    desk: deskShot
                    sc: 0.34
                    paused: !tile.playing
                }
            }
        }
    }
}
