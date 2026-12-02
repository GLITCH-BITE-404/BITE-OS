import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    visible: false
    property var cfg: ({})

    function get(path, fallback) {
        let v = root.cfg;
        const keys = String(path).split(".");
        for (let i = 0; i < keys.length; i++) {
            if (v === null || v === undefined || typeof v !== "object")
                return fallback;
            v = v[keys[i]];
        }
        return (v === undefined || v === null) ? fallback : v;
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/serpantinum/bite-widgets.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const raw = typeof text === "function" ? text() : text;
                root.cfg = (typeof raw === "string" && raw.trim() !== "") ? JSON.parse(raw) : ({});
            } catch (e) {
                root.cfg = ({});
            }
        }
    }
}
