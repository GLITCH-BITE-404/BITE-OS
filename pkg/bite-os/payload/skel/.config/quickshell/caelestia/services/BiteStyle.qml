pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Singleton {
    id: root

    property string glitch: "subtle"
    property string lockStyle: "matrix"
    property string unlockFx: "unzip"
    property bool holdPower: true
    property bool hacker: false
    property string hackShow: "popups"

    signal hackCover
    signal hackBite
    signal hackOff

    readonly property bool calm: PowerProfiles.profile === PowerProfile.PowerSaver
    readonly property bool glitchOn: glitch !== "off"
    readonly property real glitchPeak: glitch === "loud" ? 1.0 : 0.6
    readonly property int glitchDuration: glitch === "loud" ? 380 : 240
    readonly property string shaderDir: Quickshell.shellPath("assets/shaders/biteos")
    readonly property string configPath: Quickshell.env("HOME") + "/.config/caelestia/bite-style.json"

    function pick(value: var, allowed: var): string {
        return allowed.indexOf(value) >= 0 ? value : allowed[0];
    }

    function applyText(txt: string): void {
        let o = {};
        try {
            o = JSON.parse(txt || "{}");
        } catch (e) {
            return;
        }
        root.glitch = pick(o.glitch, ["subtle", "loud", "off"]);
        root.lockStyle = pick(o.lockStyle, ["matrix", "dedsec", "plain"]);
        root.unlockFx = pick(o.unlockFx, ["unzip", "crt"]);
        root.holdPower = o.holdPower !== false;
        root.hackShow = pick(o.hackShow, ["popups", "terminals", "off"]);
    }

    function toggleHacker(): void {
        Quickshell.execDetached([`${Quickshell.env("HOME")}/.config/hypr/scripts/glitch-mode.sh`]);
    }

    function save(key: string, value: var): void {
        root[key] = value;
        const o = {
            glitch: root.glitch,
            lockStyle: root.lockStyle,
            unlockFx: root.unlockFx,
            holdPower: root.holdPower,
            hackShow: root.hackShow
        };
        Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" > \"$2.tmp\" && mv \"$2.tmp\" \"$2\"", "sh", JSON.stringify(o, null, 2), root.configPath]);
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
