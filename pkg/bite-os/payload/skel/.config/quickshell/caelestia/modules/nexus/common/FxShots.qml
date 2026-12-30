pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.components.images
import qs.services
import qs.modules.lock
import qs.modules.notifications

Item {
    id: root

    required property ShellScreen screen
    property bool active

    readonly property int sw: screen?.width ?? 1920
    readonly property int sh: screen?.height ?? 1080
    readonly property string look: [Wallpapers.current, Colours.palette.m3surface, Colours.palette.m3primary, sw, sh].join("|")

    function refresh(): void {
        if (active && BiteStyle.shots.look !== look) {
            wait.restart();
        } else if (!active) {
            wait.stop();
            studio.active = false;
        }
    }

    function shoot(): void {
        const set = studio.item;
        const got = {
            look: root.look,
            sw: root.sw,
            sh: root.sh,
            cornerW: set.corner.width,
            cornerH: set.corner.height,
            cardX: set.cardX,
            cardY: set.cardY,
            cardW: set.card.width,
            cardH: set.card.height
        };
        const jobs = [["desk", set.desk, null], ["corner", set.corner, null], ["card", set.card, null], ["lock", set.lock, Qt.size(960, Math.round(960 * root.sh / root.sw))]];
        const next = () => {
            const job = jobs.shift();
            if (!job) {
                BiteStyle.shots = got;
                studio.active = false;
                return;
            }
            const keep = r => {
                got[job[0]] = r;
                next();
            };
            const ok = job[2] ? job[1].grabToImage(keep, job[2]) : job[1].grabToImage(keep);
            if (!ok)
                next();
        };
        next();
    }

    width: 0
    height: 0
    clip: true

    onActiveChanged: refresh()
    onLookChanged: refresh()
    Component.onCompleted: refresh()

    Timer {
        id: wait

        interval: 450
        onTriggered: {
            studio.active = true;
            settle.tries = 0;
            settle.interval = 900;
            settle.restart();
        }
    }

    Timer {
        id: settle

        property int tries

        interval: 900
        onTriggered: {
            if (!studio.item)
                return;
            if (!studio.item.loaded && tries < 12) {
                tries++;
                interval = 200;
                restart();
                return;
            }
            root.shoot();
        }
    }

    Loader {
        id: studio

        active: false

        sourceComponent: Item {
            id: set

            readonly property Item desk: deskItem
            readonly property Item corner: cornerItem
            readonly property Item card: cardItem
            readonly property Item lock: lockItem
            readonly property bool loaded: deskWall.status !== Image.Loading && lockWall.status !== Image.Loading
            readonly property int pad: Tokens.padding.large
            readonly property int edge: Config.border.thickness
            readonly property real cardX: pad
            readonly property real cardY: pad

            Item {
                id: deskItem

                width: root.sw
                height: root.sh

                ScreencopyView {
                    anchors.fill: parent
                    captureSource: root.screen
                }

                StyledClippingRect {
                    anchors.fill: parent
                    anchors.margins: set.edge
                    anchors.leftMargin: Tokens.sizes.bar.innerWidth + Math.max(Tokens.padding.small, set.edge) * 2
                    radius: Config.border.rounding
                    color: "black"

                    CachingImage {
                        id: deskWall

                        x: -parent.anchors.leftMargin
                        y: -set.edge
                        width: root.sw
                        height: root.sh
                        path: Wallpapers.current
                    }
                }
            }

            StyledRect {
                id: cornerItem

                width: cardItem.width + set.pad * 2
                height: cardItem.height + set.pad * 2
                color: Colours.palette.m3surface
                bottomLeftRadius: Config.border.rounding
            }

            Item {
                id: cardItem

                width: Tokens.sizes.notifs.width - set.pad * 2
                height: note.implicitHeight

                Notification {
                    id: note

                    width: parent.width
                    implicitWidth: parent.width
                    modelData: NotifData {
                        summary: "BITE-OS"
                        body: qsTr("This is how your notifications come in")
                        appName: "BITE-OS"
                        hints: ({})
                    }
                }
            }

            Item {
                id: lockItem

                width: root.sw
                height: root.sh

                CachingImage {
                    id: lockWall

                    anchors.fill: parent
                    path: Wallpapers.current

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        autoPaddingEnabled: false
                        blurEnabled: true
                        blur: 1
                        blurMax: 64
                        saturation: -0.35
                        brightness: -0.15
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    color: "#000000"
                    opacity: 0.45
                }

                LockPose {
                    anchors.fill: parent
                    real: true
                }
            }
        }
    }
}
