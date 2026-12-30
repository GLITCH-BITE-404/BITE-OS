pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower

Singleton {
    id: root

    property string glitch: "subtle"
    property bool lockLayer: true
    property string popupFx: "blast"
    property string popupAnim: "default"
    property string notifFx: "bite"
    property string lockStyle: "dedsec"
    property string unlockFx: "unzip"
    property bool calmSaver: true
    property string fxSpeed: "normal"

    property Item preview: null
    property var shots: ({})
    signal showPopup
    signal showLock

    readonly property real pace: fxSpeed === "slow" ? 1.7 : fxSpeed === "fast" ? 0.65 : 1.0
    readonly property bool powerSaver: PowerProfiles.profile === PowerProfile.PowerSaver
    readonly property bool calm: calmSaver && powerSaver

    readonly property bool glitchOn: glitch === "subtle" || glitch === "loud"
    readonly property bool glitchLoud: glitch === "loud"
    readonly property real glitchPeak: glitch === "loud" ? 1.0 : 0.6
    readonly property int glitchDuration: glitch === "loud" ? 380 : 240
    readonly property string shaderDir: (Quickshell.env("SERPANTINUM_DIR") || "") + "/assets/shaders/biteos"
    readonly property string configPath: Quickshell.env("HOME") + "/.config/serpantinum/bite-style.json"

    function desktopCovered(screenName) {
        if (!screenName) return false;
        const mons = Hyprland.monitors.values;
        for (let i = 0; i < mons.length; i++) {
            const m = mons[i];
            if (m.name !== screenName) continue;
            const ws = m.activeWorkspace;
            if (!ws) return false;
            if (ws.hasFullscreen) return true;
            const tl = ws.toplevels.values;
            for (let j = 0; j < tl.length; j++) {
                const o = tl[j].lastIpcObject;
                if (!o || !o.floating) return true;
            }
            return false;
        }
        return false;
    }

    function applyText(txt) {
        let o = {};
        try { o = JSON.parse(txt || "{}"); } catch (e) { return; }
        root.glitch = (o.glitch === "off" || o.glitch === "loud") ? o.glitch : "subtle";
        root.lockLayer = o.lockLayer !== false;
        root.popupFx = ["blast", "scan", "hex"].indexOf(o.popupFx) >= 0 ? o.popupFx : "blast";
        root.popupAnim = ["default", "drop", "zoom", "flip", "unfold", "swing"].indexOf(o.popupAnim) >= 0 ? o.popupAnim : "default";
        root.notifFx = ["bite", "slice", "static", "pixel"].indexOf(o.notifFx) >= 0 ? o.notifFx : "bite";
        root.lockStyle = o.lockStyle === "matrix" ? "matrix" : "dedsec";
        root.unlockFx = o.unlockFx === "crt" ? "crt" : "unzip";
        root.calmSaver = o.calmSaver !== false;
        root.fxSpeed = ["slow", "fast"].indexOf(o.fxSpeed) >= 0 ? o.fxSpeed : "normal";
    }

    function save(key, value) {
        let o = { glitch: root.glitch, lockLayer: root.lockLayer,
                  popupFx: root.popupFx, popupAnim: root.popupAnim, notifFx: root.notifFx,
                  lockStyle: root.lockStyle, unlockFx: root.unlockFx, calmSaver: root.calmSaver, fxSpeed: root.fxSpeed };
        o[key] = value;
        root[key] = value;
        let json = JSON.stringify(o, null, 2);
        Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" > \"$2.tmp\" && mv \"$2.tmp\" \"$2\"", "sh", json, root.configPath]);
    }

    FileView {
        id: file
        path: root.configPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.applyText(text())
    }
}
