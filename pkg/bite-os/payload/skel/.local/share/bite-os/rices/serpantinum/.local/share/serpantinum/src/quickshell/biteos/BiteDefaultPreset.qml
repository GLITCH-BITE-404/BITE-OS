import QtQuick
import Quickshell
import Quickshell.Io
import "../"

Item {
    id: root
    visible: false

    readonly property string assetsDir: Caching.serpantinumDir + "/assets"
    readonly property string presetPath: root.assetsDir + "/presets/bite-os.json"

    function safeName(name) {
        return String(name || "").replace(/[^a-zA-Z0-9_-]/g, "_");
    }

    function applyPreset(preset) {
        if (!preset || !preset.settings) return;
        let settings = CommunityPresets.mergeSettings(Config.rawSettings || {}, preset.settings);
        if (preset.notificationSound) {
            settings = CommunityPresets.mergeSettings(settings, { "notifications": { "soundFile": root.assetsDir + "/" + preset.notificationSound } });
        }
        let finalSettings = CommunityPresets.withLocalMachineSettings(CommunityPresets.withInstalledDockApps(settings));
        let settingsChanged = !Config.areEqual(Config.rawSettings, finalSettings);
        let wallpaper = preset.wallpaper ? (root.assetsDir + "/" + preset.wallpaper) : "";

        let snapshotMon = preset.snapshot && preset.snapshot.screen ? root.safeName(preset.snapshot.screen) : "";
        let widgetEntries = [];
        let widgets = preset.widgets || {};
        for (let mon in widgets) {
            let screen = Quickshell.screens.find(s => root.safeName(s.name) === mon);
            if (!screen && mon === snapshotMon && Quickshell.screens.length > 0) screen = Quickshell.screens[0];
            if (!screen) continue;
            widgetEntries.push({ mon: root.safeName(screen.name), list: CommunityPresets.fitWidgets(widgets[mon], preset, preset.settings, screen) });
        }

        let stages = [];
        if (wallpaper !== "") {
            stages.push(function() {
                if (settingsChanged) Matugen.suppressAutoGenerate = true;
                Quickshell.screens.forEach(s => Wallpaper.setWallpaper(s.name, wallpaper, "fade"));
            });
        }
        if (settingsChanged) {
            stages.push(function() {
                Matugen.suppressAutoGenerate = false;
                Config.replaceSettings(finalSettings);
            });
        }
        if (widgetEntries.length > 0) {
            stages.push(function() {
                widgetEntries.forEach(e => CommunityPresets.applyWidgets(e.mon, e.list));
            });
        }
        if (preset.lockscreen) {
            stages.push(function() {
                CommunityPresets.applyLockscreen(preset.lockscreen);
            });
        }
        CommunityPresets.runStaged(stages);
    }

    Connections {
        target: FirstLaunch
        function onFirstLaunchFinished() {
            if (!presetProc.running) presetProc.running = true;
        }
    }

    Process {
        id: presetProc
        running: false
        command: ["cat", root.presetPath]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.applyPreset(JSON.parse(this.text));
                } catch (e) {}
            }
        }
    }
}
