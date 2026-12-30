import QtQuick
import "../"

Rectangle {
    id: tile
    required property var rootObj
    property string kind: ""
    property string value: ""
    property string label: ""
    property bool selected: false
    readonly property bool playing: BiteStyle.preview === tile
    signal picked()

    function s(v) { return rootObj.s(v); }

    implicitHeight: stage.height + name.implicitHeight + s(18)
    radius: ThemeBackend.borderRadius
    color: mouse.containsMouse ? ThemeBackend.surface1 : ThemeBackend.surface0
    border.width: selected ? s(2) : 0
    border.color: ThemeBackend.mauve
    Behavior on color { ColorAnimation { duration: 120 } }

    function play() {
        if (!visible || !scene.item) return;
        BiteStyle.preview = tile;
        scene.item.play();
        rest.restart();
    }

    Timer { id: rest; interval: 1900 * Math.max(1, BiteStyle.pace); onTriggered: if (mouse.containsMouse) tile.play(); else tile.stop() }

    function stop() {
        rest.stop();
        if (tile.playing) BiteStyle.preview = null;
    }

    onVisibleChanged: if (!visible) tile.stop()
    Component.onDestruction: tile.stop()

    Item {
        id: stage
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: tile.s(6)
        height: Math.round(width * 9 / 16)
        clip: true

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: ThemeBackend.crust }
                GradientStop { position: 1.0; color: Qt.tint(ThemeBackend.crust, Qt.alpha(ThemeBackend.mauve, 0.35)) }
            }
        }

        Loader {
            id: scene
            anchors.fill: parent
            active: tile.visible
            sourceComponent: ({ notif: notifScene, popupFx: fxScene, popupAnim: animScene, lock: lockScene, unlock: unlockScene })[tile.kind] || null
        }
    }

    Text {
        id: name
        anchors.bottom: parent.bottom
        anchors.bottomMargin: tile.s(6)
        anchors.horizontalCenter: parent.horizontalCenter
        text: tile.label
        font.family: ThemeBackend.fontFamily
        font.pixelSize: tile.s(11)
        font.bold: tile.selected
        color: tile.selected ? ThemeBackend.mauve : ThemeBackend.text
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: tile.play()
        onClicked: { tile.picked(); tile.play(); }
    }

    component Card: Rectangle {
        radius: tile.s(5)
        color: ThemeBackend.surface1
        border.width: 1
        border.color: ThemeBackend.surface2
        Rectangle { x: parent.width * 0.08; y: parent.height * 0.2; width: parent.width * 0.5; height: Math.max(2, parent.height * 0.09); radius: height / 2; color: ThemeBackend.text }
        Rectangle { x: parent.width * 0.08; y: parent.height * 0.42; width: parent.width * 0.78; height: Math.max(2, parent.height * 0.07); radius: height / 2; color: ThemeBackend.overlay2 }
        Rectangle { x: parent.width * 0.08; y: parent.height * 0.6; width: parent.width * 0.66; height: Math.max(2, parent.height * 0.07); radius: height / 2; color: ThemeBackend.overlay2 }
    }

    Component {
        id: notifScene
        Item {
            function play() { notifFx.enter(); }
            Card {
                id: notifCard
                anchors.centerIn: parent
                width: parent.width * 0.8
                height: parent.height * 0.5
                layer.enabled: notifFx.active
                layer.effect: notifFx.effect
                BiteNotifFx { id: notifFx; target: notifCard; style: tile.value }
            }
        }
    }

    Component {
        id: fxScene
        Item {
            id: fxBox
            function play() { vfx.fire(1.0); }
            Card { id: fxCard; anchors.centerIn: parent; width: parent.width * 0.56; height: parent.height * 0.6 }
            PopupVfx {
                id: vfx
                anchors.fill: parent
                frame: Qt.rect(fxCard.x, fxCard.y, fxCard.width, fxCard.height)
                radius: fxCard.radius
                sc: fxBox.height / 420
                style: tile.value
            }
        }
    }

    Component {
        id: animScene
        Item {
            function play() { motion.open(); }
            PopupMotion { id: motion; style: tile.value; sc: parent.height / 420 }
            Card {
                id: animCard
                anchors.centerIn: parent
                width: parent.width * 0.56
                height: parent.height * 0.6
                transform: [
                    Translate { x: motion.tx; y: motion.ty },
                    Scale {
                        origin.x: motion.originLeft ? 0 : animCard.width / 2
                        origin.y: motion.originTop ? 0 : animCard.height / 2
                        xScale: motion.sx; yScale: motion.sy
                    },
                    Rotation {
                        origin.x: motion.originLeft ? 0 : animCard.width / 2
                        origin.y: motion.originTop ? 0 : animCard.height / 2
                        axis: motion.axis
                        angle: motion.angle
                    }
                ]
            }
        }
    }

    component MiniClock: Text {
        anchors.centerIn: parent
        text: Qt.formatTime(new Date(), "hh:mm")
        font.family: ThemeBackend.fontFamily
        font.pixelSize: parent.height * 0.26
        font.bold: true
        color: ThemeBackend.text
    }

    Component {
        id: lockScene
        Item {
            id: lockBox
            property bool warm: true
            function play() {}
            Timer { interval: 1600; running: true; onTriggered: lockBox.warm = false }
            MiniClock {}
            DedsecLockLayer {
                visible: tile.value !== "plain"
                style: tile.value
                preview: true
                sc: 0.42
                paused: !tile.playing && !lockBox.warm
            }
        }
    }

    Component {
        id: unlockScene
        Item {
            id: unlockBox
            property bool gone: false
            function play() { layer.unlocking = false; unlockBox.gone = false; seq.restart(); }
            SequentialAnimation {
                id: seq
                PauseAnimation { duration: 450 }
                PropertyAction { target: layer; property: "unlocking"; value: true }
                PauseAnimation { duration: 560 }
                PropertyAction { target: unlockBox; property: "gone"; value: true }
                PropertyAction { target: layer; property: "unlocking"; value: false }
            }
            Card { anchors.centerIn: parent; width: parent.width * 0.62; height: parent.height * 0.66; visible: unlockBox.gone }
            Item {
                anchors.fill: parent
                visible: !unlockBox.gone
                MiniClock {}
                DedsecLockLayer { id: layer; visible: true; style: "dedsec"; unlockFx: tile.value; sc: 0.42; paused: !tile.playing }
            }
        }
    }
}
