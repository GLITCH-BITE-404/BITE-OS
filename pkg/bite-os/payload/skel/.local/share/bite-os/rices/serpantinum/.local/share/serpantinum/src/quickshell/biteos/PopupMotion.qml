import QtQuick
import "../"

Item {
    id: root
    visible: false
    property real sc: 1.0
    property string style: BiteStyle.popupAnim
    property string activeStyle: style
    property real t: 1.0
    readonly property real u: 1.0 - t

    function open() {
        root.activeStyle = root.style;
        closeAnim.stop();
        if (root.activeStyle === "default" || !BiteStyle.glitchOn) { root.t = 1.0; return; }
        root.t = 0.0;
        openAnim.easing.type = ({ drop: Easing.OutBack, zoom: Easing.OutBack, flip: Easing.OutBack,
                                   unfold: Easing.OutExpo, swing: Easing.OutBack })[root.activeStyle] || Easing.OutCubic;
        openAnim.easing.overshoot = ({ drop: 1.4, zoom: 2.2, flip: 1.2, swing: 1.6 })[root.activeStyle] || 1.0;
        openAnim.duration = (({ drop: 460, zoom: 420, flip: 520, unfold: 380, swing: 520 })[root.activeStyle] || 400) * BiteStyle.pace;
        openAnim.restart();
    }
    function close() {
        openAnim.stop();
        if (root.activeStyle === "default" || !BiteStyle.glitchOn) { root.t = 1.0; return; }
        closeAnim.restart();
    }

    NumberAnimation { id: openAnim; target: root; property: "t"; to: 1.0 }
    NumberAnimation { id: closeAnim; target: root; property: "t"; to: 0.0; duration: 140; easing.type: Easing.InCubic }

    readonly property bool on: activeStyle !== "default"
    readonly property real tx: on && activeStyle === "swing" ? -root.s(70) * u : 0
    readonly property real ty: !on ? 0 : (activeStyle === "drop" ? -root.s(110) * u : 0)
    readonly property real sx: !on ? 1 : (activeStyle === "zoom" ? 0.45 + 0.55 * t : 1)
    readonly property real sy: !on ? 1 : (activeStyle === "zoom" ? 0.45 + 0.55 * t
                                        : (activeStyle === "unfold" ? Math.max(0.012, t) : 1))
    readonly property real angle: !on ? 0 : (activeStyle === "flip" ? -88 * u : (activeStyle === "swing" ? -14 * u : 0))
    readonly property vector3d axis: activeStyle === "flip" ? Qt.vector3d(1, 0, 0) : Qt.vector3d(0, 0, 1)
    readonly property bool originTop: activeStyle === "flip" || activeStyle === "swing"
    readonly property bool originLeft: activeStyle === "swing"
    function s(v) { return v * root.sc; }
}
