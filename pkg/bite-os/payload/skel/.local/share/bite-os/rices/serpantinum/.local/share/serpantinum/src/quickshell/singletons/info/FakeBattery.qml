pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Item {
    id: root

    property bool active: false
    property int fakeLevel: -1          // 0-100, or -1 = real
    property int fakeState: -1          // UPowerDeviceState value, or -1 = real

    readonly property real percentage: (active && fakeLevel >= 0) ? fakeLevel / 100 : UPower.displayDevice.percentage
    readonly property int state: (active && fakeState >= 0) ? fakeState : UPower.displayDevice.state

    function apply(txt) {
        let o = {};
        try { o = JSON.parse(txt || "{}") || {}; } catch (e) { o = {}; }
        let lvl = (typeof o.level === "number") ? Math.max(0, Math.min(100, Math.round(o.level))) : -1;
        let st = -1;
        switch (String(o.status || "").toLowerCase()) {
            case "charging":     st = UPowerDeviceState.Charging; break;
            case "discharging":  st = UPowerDeviceState.Discharging; break;
            case "full":         st = UPowerDeviceState.FullyCharged; break;
            case "not-charging": st = UPowerDeviceState.PendingCharge; break;
        }
        root.fakeLevel = lvl;
        root.fakeState = st;
        root.active = lvl >= 0 || st >= 0;
    }

    FileView {
        id: file
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/bitebat.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.apply(text())
        onLoadFailed: root.apply("{}")
    }
}
