import QtQuick
import "../reusables"

GuideSearchAnchor {
    id: hit
    icon: "󰉁"

    Connections {
        target: hit.effectiveRootObj
        ignoreUnknownSignals: true
        function onHighlightTokenChanged() {
            const r = hit.effectiveRootObj;
            if (String(r.highlightedSettingId).toLowerCase() === hit.effectiveSettingId.toLowerCase() && hit.isOwnTabLive()) hit.ensureVisibleInFlickable();
        }
    }
}
