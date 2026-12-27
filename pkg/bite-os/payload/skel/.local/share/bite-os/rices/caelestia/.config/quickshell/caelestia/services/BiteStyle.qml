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
    property bool rain: false

    signal hacked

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
        root.rain = o.rain === true;
    }

    function setHacker(on: bool): void {
        root.save("rain", on);
        if (on)
            root.hacked();
    }

    function save(key: string, value: var): void {
        root[key] = value;
        const o = {
            glitch: root.glitch,
            lockStyle: root.lockStyle,
            unlockFx: root.unlockFx,
            holdPower: root.holdPower,
            rain: root.rain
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

    IpcHandler {
        function toggleRain(): void {
            root.setHacker(!root.rain);
        }

        target: "biteStyle"
    }
}
