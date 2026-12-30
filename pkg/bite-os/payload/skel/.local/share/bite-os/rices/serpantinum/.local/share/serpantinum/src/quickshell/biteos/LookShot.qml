import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../"
import "../lock/redactor"

Scope {
    id: root

    property bool open: false
    property string kind: "lock"
    property bool leaving: false
    readonly property var safe: ["clock", "user", "avatar", "lockstatus", "password", "keyboard", "battery", "fingerprint",
        "widget:clock", "widget:cpu", "widget:ram", "widget:temp", "widget:disk", "widget:battery"]

    IpcHandler {
        target: "lookShot"
        function pose(kind: string): void {
            demo.stop();
            root.leaving = false;
            root.kind = kind === "login" ? "login" : "lock";
            root.open = true;
            closer.restart();
        }
        function hide(): void {
            root.open = false;
        }
        function apply(path: string): void {
            job.path = "";
            job.path = path;
        }
    }

    FileView {
        id: job
        printErrors: false
        onLoaded: {
            let o = null;
            try {
                o = JSON.parse(text());
            } catch (e) {
                return;
            }
            root.putOn(o);
        }
    }

    function putOn(o) {
        const next = Config.cloneValue(Config.rawSettings || {});
        for (const k in o.settings || {}) {
            if (o.settings[k] === null) delete next[k];
            else next[k] = o.settings[k];
        }
        const changed = !Config.areEqual(Config.rawSettings, next);
        const stages = [];
        if (o.wallpaper) stages.push(function() {
            if (changed) Matugen.suppressAutoGenerate = true;
            Quickshell.screens.forEach(s => Wallpaper.setWallpaper(s.name, o.wallpaper, "fade"));
        });
        if (changed) stages.push(function() {
            Matugen.suppressAutoGenerate = false;
            Config.replaceSettings(next);
        });
        if (Array.isArray(o.widgets) && o.monitor) stages.push(function() {
            CommunityPresets.applyWidgets(o.monitor, o.widgets);
        });
        if (o.lockscreen) stages.push(function() {
            CommunityPresets.applyLockscreen(o.lockscreen);
        });
        CommunityPresets.runStaged(stages);
    }

    Connections {
        target: BiteStyle
        function onShowLock() {
            root.kind = "lock";
            root.leaving = false;
            root.open = true;
            closer.restart();
            demo.restart();
        }
    }

    SequentialAnimation {
        id: demo
        PauseAnimation { duration: 2400 }
        PropertyAction { target: root; property: "leaving"; value: true }
        PauseAnimation { duration: 640 }
        PropertyAction { target: root; property: "open"; value: false }
        PropertyAction { target: root; property: "leaving"; value: false }
    }

    Timer {
        id: closer
        interval: 8000
        onTriggered: root.open = false
    }

    QtObject {
        id: fakeCtx
        readonly property string currentUser: I18n.t("lock.default_user")
        readonly property string faceIconPath: ""
        readonly property bool backdropSettled: true
        readonly property bool skipIntroAnim: true
        readonly property bool isPlayingIntro: false
        readonly property bool isUnlocking: false
        property bool inputActive: true
        property bool powerMenuOpen: false
        readonly property var surface: ({ screen: null })
        readonly property QtObject rootLock: QtObject {
            readonly property bool locked: true
        }
        readonly property QtObject root: QtObject {
            readonly property bool isDesktop: false
            readonly property bool fingerprintAvailable: LockLayoutStore.fingerprintSupported
            readonly property int fingerprintMaxAttempts: 5
        }
        readonly property QtObject lockUI: QtObject {
            property bool failed: false
            property bool authenticating: false
            property bool lockedOut: false
            property string passwordText: ""
            property string statusText: I18n.t("lock.status.locked")
            readonly property int fpFailures: 0
            readonly property string fpState: "ready"
            readonly property string fpLabel: I18n.t("lock.fingerprint.ready")
            function submitPassword(text) {}
        }
        readonly property QtObject idleTimer: QtObject {
            function restart() {}
        }
        function restoreFocus() {}
    }

    component SafeView: Item {
        id: safeView
        property string scope: "screen"

        LockLayoutView {
            id: layoutView
            anchors.fill: parent
            scope: safeView.scope
            ctx: fakeCtx
            function tidy() {
                for (const c of layoutView.children)
                    if (c.sType !== undefined) c.visible = root.safe.indexOf(c.sType) >= 0;
            }
            onChildrenChanged: tidy()
            Component.onCompleted: tidy()
        }

        Repeater {
            model: LockLayoutStore.modelFor(safeView.scope)
            Rectangle {
                visible: root.safe.indexOf(model.itype) < 0
                x: model.ix
                y: model.iy
                width: model.iw
                height: model.ih
                radius: ThemeBackend.borderRadius
                color: Qt.alpha(ThemeBackend.surface1, 0.5)
            }
        }
    }

    LazyLoader {
        active: root.open

        PanelWindow {
            id: win
            screen: Compositor.focusedScreen()
            color: "black"
            WlrLayershell.namespace: "bite-look-shot"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true

            Image {
                anchors.fill: parent
                source: "file://" + Caching.getCacheDir("wallpaper") + "/current_wallpaper_" + win.screen.name + ".png"
                fillMode: Image.PreserveAspectCrop
                layer.enabled: true
                layer.effect: MultiEffect {
                    autoPaddingEnabled: false
                    blurEnabled: true
                    blur: root.kind === "login" ? 1 : 0.6
                    blurMax: 64
                    brightness: -0.15
                }
            }

            Item {
                width: LockLayoutStore.refW
                height: LockLayoutStore.refH
                anchors.centerIn: parent
                scale: Math.min(win.width / width, win.height / height)

                SafeView {
                    anchors.fill: parent
                    visible: root.kind === "lock"
                    scope: "screen"
                }

                Rectangle {
                    visible: root.kind === "login"
                    x: LockLayoutStore.panelX >= 0 ? LockLayoutStore.panelX : (LockLayoutStore.refW - width) / 2
                    y: LockLayoutStore.panelY >= 0 ? LockLayoutStore.panelY : (LockLayoutStore.refH - height) / 2
                    width: LockLayoutStore.panelW
                    height: LockLayoutStore.panelH
                    radius: ThemeBackend.borderRadius * 1.5
                    color: Qt.alpha(ThemeBackend.surface0, ThemeBackend.elementOpacity * LockLayoutStore.panelOpacity)
                    clip: true

                    SafeView {
                        anchors.fill: parent
                        scope: "panel"
                    }
                }
            }

            DedsecLockLayer { unlocking: root.leaving }
        }
    }
}
