import QtQuick
import Quickshell
import Quickshell.Wayland
import "../"
import "../notifications/types" as Types

Item {
    id: root
    required property var rootObj
    property bool active: false

    readonly property var screen: Compositor.focusedScreen()
    readonly property int sw: screen ? screen.width : 1920
    readonly property int sh: screen ? screen.height : 1080
    readonly property string wallpaper: "file://" + Caching.getCacheDir("wallpaper") + "/current_wallpaper_" + (screen ? screen.name : "") + ".png"
    readonly property string look: [Wallpaper.getWallpaperPath(screen ? screen.name : ""), ThemeBackend.base, ThemeBackend.mauve, ThemeBackend.borderRadius, SurfaceRegistry.barPosition, sw, sh].join("|")

    width: 0
    height: 0
    clip: true

    onActiveChanged: refresh()
    onLookChanged: refresh()
    Component.onCompleted: refresh()

    function refresh() {
        if (active && BiteStyle.shots.look !== look) wait.restart();
        else if (!active) { wait.stop(); studio.active = false; }
    }

    Timer { id: wait; interval: 450; onTriggered: { studio.active = true; settle.restart(); } }
    Timer { id: settle; interval: 700; onTriggered: if (studio.item) root.shoot() }

    function shoot() {
        const set = studio.item;
        const got = { look: root.look, sw: root.sw, sh: root.sh, cardW: set.card.width, cardH: set.card.height, popW: root.rootObj.width, popH: root.rootObj.height };
        const jobs = [["desk", set.desk, null], ["card", set.card, null], ["lock", set.lock, Qt.size(960, Math.round(960 * root.sh / root.sw))]];
        const next = function() {
            if (!studio.active) return;
            const job = jobs.shift();
            if (!job) {
                BiteStyle.shots = got;
                studio.active = false;
                late.restart();
                return;
            }
            const keep = function(r) { got[job[0]] = r; next(); };
            const ok = job[2] ? job[1].grabToImage(keep, job[2]) : job[1].grabToImage(keep);
            if (!ok) next();
        };
        next();
    }

    Timer {
        id: late
        interval: 500
        onTriggered: if (root.active) root.rootObj.grabToImage(r => BiteStyle.shots = Object.assign({}, BiteStyle.shots, { pop: r }))
    }

    Loader {
        id: studio
        active: false
        sourceComponent: Item {
            readonly property Item desk: deskItem
            readonly property Item card: cardItem
            readonly property Item lock: lockItem

            Item {
                id: deskItem
                width: root.sw
                height: root.sh

                Image {
                    anchors.fill: parent
                    source: root.wallpaper
                    sourceSize: Qt.size(root.sw, root.sh)
                    fillMode: Image.PreserveAspectCrop
                }

                Item {
                    readonly property string at: SurfaceRegistry.barPosition
                    readonly property int thick: SurfaceRegistry.barThickness
                    x: at === "right" ? root.sw - thick : 0
                    y: at === "bottom" ? root.sh - thick : 0
                    width: at === "left" || at === "right" ? thick : root.sw
                    height: at === "left" || at === "right" ? root.sh : thick
                    visible: !SurfaceRegistry.barAutohide
                    clip: true

                    ScreencopyView {
                        x: -parent.x
                        y: -parent.y
                        width: root.sw
                        height: root.sh
                        captureSource: root.screen
                    }
                }
            }

            Item {
                id: cardItem
                width: root.rootObj.s(350)
                height: note.implicitHeight
                readonly property var host: root.rootObj

                Types.Default {
                    id: note
                    width: parent.width
                    root: cardItem.host
                    delegateWrapper: QtObject {
                        readonly property bool isPopupContext: true
                        readonly property var actionArray: []
                    }
                    model: ({ summary: "BITE-OS", body: "This is how your notifications come in", appName: "BITE-OS", displayName: "BITE-OS", urgency: 1, read: true, timestamp: Date.now() - 5000 })
                }
            }

            LockPose {
                id: lockItem
                width: root.sw
                height: root.sh
                screen: root.screen
            }
        }
    }
}
