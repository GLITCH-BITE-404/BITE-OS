pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Singleton {
    id: root

    property bool hush: false
    property string glitch: "subtle"
    property string lockStyle: "matrix"
    property string unlockSet: "shatter"
    property string unlockRoll: "shatter"
    readonly property string unlockFx: unlockSet === "random" ? unlockRoll : unlockSet
    property string notifFx: "glitch"
    property string fxSpeed: "normal"
    property bool holdPower: true
    property bool hacker: false
    property string hackShow: "popups"
    property string hackColor: "yellow"
    property string hackCursor: "match"
    property string hackAnim: "random"
    property string hackPace: "normal"
    property string hackGlass: "bit"
    property string hackIntro: "full"

    property Item preview: null
    property var shots: ({})
    property string unfolded: ""

    signal showLock
    signal hackCover
    signal hackBite
    signal hackOff

    readonly property bool calm: PowerProfiles.profile === PowerProfile.PowerSaver
    readonly property bool glitchOn: glitch !== "off"
    readonly property bool glitchLoud: glitch === "loud"
    readonly property real pace: fxSpeed === "slow" ? 1.7 : fxSpeed === "fast" ? 0.65 : 1.0
    readonly property int unlockTime: unlockTimeOf(unlockFx)
    readonly property real glitchPeak: glitch === "loud" ? 1.0 : 0.6
    readonly property int glitchDuration: glitch === "loud" ? 380 : 240
    readonly property string shaderDir: Quickshell.shellPath("assets/shaders/biteos")
    readonly property string configPath: Quickshell.env("HOME") + "/.config/caelestia/bite-style.json"

    function unlockTimeOf(style: string): int {
        return (style === "jaws" ? 1800 : 900) * root.pace;
    }

    function rollUnlock(last: string): string {
        const all = ["shatter", "crt"].concat(root.extras("unlock").map(e => e.value)).filter(v => v !== last);
        return all[Math.floor(Math.random() * all.length)];
    }

    function reroll(): void {
        root.unlockRoll = root.rollUnlock(root.unlockRoll);
    }

    function pick(value: var, core: var, kind: string): string {
        return core.indexOf(value) >= 0 || (kind && root.packed(kind, value)) ? value : core[0];
    }

    function applyText(txt: string): void {
        try {
            root.raw = JSON.parse(txt || "{}") || {};
        } catch (e) {
            return;
        }
        root.apply();
    }

    function apply(): void {
        const o = root.raw;
        root.glitch = pick(o.glitch, ["subtle", "loud", "off"], "");
        root.lockStyle = pick(o.lockStyle, ["matrix", "dedsec", "plain"], "lock");
        root.unlockSet = pick(o.unlockFx, ["shatter", "crt", "plain", "random"], "unlock");
        if (root.unlockRoll !== "shatter" && root.unlockRoll !== "crt" && !root.packed("unlock", root.unlockRoll))
            root.unlockRoll = "shatter";
        root.notifFx = pick(o.notifFx, ["glitch", "bite", "slice", "static", "pixel"], "notif");
        root.fxSpeed = pick(o.fxSpeed, ["normal", "slow", "fast"], "");
        root.holdPower = o.holdPower !== false;
        root.hackShow = pick(o.hackShow, ["popups", "terminals", "off"], "");
        root.hackColor = pick(o.hackColor, ["yellow", "red", "green", "blue", "pink", "white", "mix", "theme"], "");
        root.hackCursor = pick(o.hackCursor, ["match", "cycle", "off"], "");
        root.hackAnim = pick(o.hackAnim, ["random", "mask", "laugh", "spin", "crowd", "heads", "globe"], "");
        root.hackPace = pick(o.hackPace, ["normal", "calm", "crazy"], "");
        root.hackGlass = pick(o.hackGlass, ["bit", "solid", "lot"], "");
        root.hackIntro = pick(o.hackIntro, ["full", "bite"], "");
    }

    function toggleHacker(): void {
        Quickshell.execDetached([`${Quickshell.env("HOME")}/.config/hypr/scripts/glitch-mode.sh`]);
    }

    function save(key: string, value: var): void {
        const o = Object.assign({
            glitch: root.glitch,
            lockStyle: root.lockStyle,
            unlockFx: root.unlockSet,
            notifFx: root.notifFx,
            fxSpeed: root.fxSpeed,
            holdPower: root.holdPower,
            hackShow: root.hackShow,
            hackColor: root.hackColor,
            hackCursor: root.hackCursor,
            hackAnim: root.hackAnim,
            hackPace: root.hackPace,
            hackGlass: root.hackGlass,
            hackIntro: root.hackIntro
        }, root.raw);
        o[key] = value;
        root.raw = o;
        root.apply();
        Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" > \"$2.tmp\" && mv \"$2.tmp\" \"$2\"", "sh", JSON.stringify(o, null, 2), root.configPath]);
    }

    readonly property string toysDir: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/bite-os"
    readonly property string packDir: toysDir + "/toys/bitefx"
    property bool packOn: false
    property var packList: ({})
    property var raw: ({})

    function extras(kind: string): var {
        return packOn ? packList[kind] || [] : [];
    }

    function packed(kind: string, value: string): bool {
        return extras(kind).some(e => e.value === value);
    }

    function shader(kind: string, value: string): string {
        return "file://" + (packed(kind, value) ? packDir + "/fx/" : shaderDir + "/") + value + ".frag.qsb";
    }

    function readPack(txt: string): void {
        const out = {};
        try {
            const o = JSON.parse(txt || "{}");
            for (const kind of ["notif", "popupFx", "lock", "unlock"])
                out[kind] = (Array.isArray(o[kind]) ? o[kind] : []).filter(e => e && /^[a-z0-9]+$/.test(e.value) && typeof e.text === "string").slice(0, 12).map(e => ({ value: e.value, text: e.text }));
        } catch (e) {}
        root.packList = out;
        root.apply();
    }

    function checkPack(): void {
        toys.reload();
    }

    function togglePack(): void {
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
        path: root.configPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.applyText(text())
    }

    FileView {
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/bite-hacker/workspace"
        printErrors: false
        onLoaded: root.hacker = true
    }

    IpcHandler {
        function hackCover(): void {
            root.hacker = true;
            root.hackCover();
        }

        function hackBite(): void {
            root.hackBite();
        }

        function hackOff(): void {
            root.hacker = false;
            root.hackOff();
        }

        target: "biteStyle"
    }
}
