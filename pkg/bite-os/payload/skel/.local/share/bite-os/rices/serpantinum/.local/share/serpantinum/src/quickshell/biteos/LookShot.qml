import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../"

Scope {
    id: root

    property bool open: false
    property string kind: "lock"
    property bool leaving: false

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
        function hush(on: bool): void {
            BiteStyle.hush = on;
            if (on) loud.restart(); else loud.stop();
        }
        function apply(path: string): void {
            job.path = "";
            job.path = path;
        }
    }

    Timer {
        id: loud

        interval: 60000
        onTriggered: BiteStyle.hush = false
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
            BiteStyle.reroll();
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
        PauseAnimation { duration: (BiteStyle.unlockFx === "plain" ? 400 : BiteStyle.unlockTime) + 80 }
        PropertyAction { target: root; property: "open"; value: false }
        PropertyAction { target: root; property: "leaving"; value: false }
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

            LockPose { anchors.fill: parent; kind: root.kind; screen: win.screen }

            DedsecLockLayer { unlocking: root.leaving }
        }
    }
}
