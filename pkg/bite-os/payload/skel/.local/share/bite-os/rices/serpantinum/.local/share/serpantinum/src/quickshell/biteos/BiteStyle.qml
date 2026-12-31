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
    property string unlockSet: "shatter"
    property string unlockRoll: "shatter"
    readonly property string unlockFx: unlockSet === "random" ? unlockRoll : unlockSet
    property bool calmSaver: true
    property string fxSpeed: "normal"

    property bool hush: false
    property Item preview: null
    property var shots: ({})
    property string unfolded: ""
    signal showPopup
    signal showLock

    readonly property real pace: fxSpeed === "slow" ? 1.7 : fxSpeed === "fast" ? 0.65 : 1.0
    readonly property int unlockTime: unlockTimeOf(unlockFx)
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

    function unlockTimeOf(style) {
        return (style === "jaws" ? 1800 : 900) * root.pace;
    }

    function rollUnlock(last) {
        const all = ["shatter", "crt"].concat(root.extras("unlock").map(e => e.value)).filter(v => v !== last);
        return all[Math.floor(Math.random() * all.length)];
    }

    function reroll() {
        root.unlockRoll = root.rollUnlock(root.unlockRoll);
    }

    function pick(value, core, kind) {
        return core.indexOf(value) >= 0 || (kind && root.packed(kind, value)) ? value : core[0];
    }

    function applyText(txt) {
        try { root.raw = JSON.parse(txt || "{}") || {}; } catch (e) { return; }
        root.apply();
    }

    function apply() {
        const o = root.raw;
        root.glitch = pick(o.glitch, ["subtle", "loud", "off"]);
        root.lockLayer = o.lockLayer !== false;
        root.popupFx = pick(o.popupFx, ["blast", "scan", "hex"], "popupFx");
        root.popupAnim = pick(o.popupAnim, ["default", "drop", "zoom", "flip", "unfold", "swing"]);
        root.notifFx = pick(o.notifFx, ["bite", "slice", "static", "pixel"], "notif");
        root.lockStyle = pick(o.lockStyle, ["dedsec", "matrix"], "lock");
        root.unlockSet = pick(o.unlockFx, ["shatter", "crt", "plain", "random"], "unlock");
        if (root.unlockRoll !== "shatter" && root.unlockRoll !== "crt" && !root.packed("unlock", root.unlockRoll))
            root.unlockRoll = "shatter";
        root.calmSaver = o.calmSaver !== false;
        root.fxSpeed = pick(o.fxSpeed, ["normal", "slow", "fast"]);
    }

    function save(key, value) {
        const o = Object.assign({ glitch: root.glitch, lockLayer: root.lockLayer,
                  popupFx: root.popupFx, popupAnim: root.popupAnim, notifFx: root.notifFx,
                  lockStyle: root.lockStyle, unlockFx: root.unlockSet, calmSaver: root.calmSaver, fxSpeed: root.fxSpeed }, root.raw);
        o[key] = value;
        root.raw = o;
        root.apply();
        let json = JSON.stringify(o, null, 2);
        Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" > \"$2.tmp\" && mv \"$2.tmp\" \"$2\"", "sh", json, root.configPath]);
    }

    readonly property string toysDir: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/bite-os"
    readonly property string packDir: toysDir + "/toys/bitefx"
    property bool packOn: false
    property var packList: ({})
    property var raw: ({})

    function extras(kind) {
        return packOn ? packList[kind] || [] : [];
    }

    function packed(kind, value) {
        return extras(kind).some(e => e.value === value);
    }

    function shader(kind, value) {
        return "file://" + (packed(kind, value) ? packDir + "/fx/" : shaderDir + "/") + value + ".frag.qsb";
    }

    function readPack(txt) {
        const out = {};
        try {
            const o = JSON.parse(txt || "{}");
            for (const kind of ["notif", "popupFx", "lock", "unlock"])
                out[kind] = (Array.isArray(o[kind]) ? o[kind] : []).filter(e => e && /^[a-z0-9]+$/.test(e.value) && typeof e.text === "string").slice(0, 12).map(e => ({ value: e.value, text: e.text }));
        } catch (e) {}
        root.packList = out;
        root.apply();
    }

    function checkPack() {
        toys.reload();
    }

    function togglePack() {
        Quickshell.execDetached(root.packOn ? ["bite-toys", "remove", "bitefx"] : ["kitty", "--title", "bitefx", "bash", "-c", "bite-toys update >/dev/null; bite-toys fetch bitefx && bite-toys install bitefx && echo && echo 'Done, the new effects are in the BITE-OS style settings.'; echo; read -rsn1 -p 'Press a key to close'"]);
    }

    FileView {
        id: toys
        path: root.toysDir + "/toys.installed"
        watchChanges: true
        blockLoading: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            root.packOn = text().split("\n").indexOf("bitefx") >= 0;
            packFile.reload();
            root.apply();
        }
        onLoadFailed: {
            root.packOn = false;
            root.apply();
        }
    }

    FileView {
        id: packFile
        path: root.packDir + "/effects.json"
        watchChanges: true
        blockLoading: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.readPack(text())
        onLoadFailed: root.readPack("")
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
