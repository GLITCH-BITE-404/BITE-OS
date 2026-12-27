pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: qsTr("Auto saves")
    isSubPage: true

    property var copies: []
    property string statusLine: ""
    property bool busy: false
    property string confirmDir: ""

    function when(s: string): string {
        const b = (s || "").split("-");
        return (b.length === 2 && b[0].length === 8 && b[1].length >= 4)
            ? (b[0].slice(4, 6) + "/" + b[0].slice(6, 8) + " " + b[1].slice(0, 2) + ":" + b[1].slice(2, 4))
            : "";
    }

    function why(kind: string, w: string): string {
        if (kind === "LAST")
            return qsTr("how you left it last time");
        if (kind === "CRASHED")
            return qsTr("failed to start — set aside by the watchdog");
        if (w.indexOf("before-load-") === 0)
            return qsTr("before switching to %1").arg(w.slice(12));
        if (w === "before-rollback")
            return qsTr("before a rollback");
        return w;
    }

    function shq(s: string): string {
        return "'" + String(s).replace(/'/g, "'\\''") + "'";
    }

    function refresh(): void {
        root.confirmDir = "";
        if (!lister.running)
            lister.running = true;
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Process {
            id: lister

            running: true
            command: ["bash", "-c", "~/.config/glitch/bin/rice autolist"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const out = [];
                    for (const l of text.trim().split("\n")) {
                        if (!l)
                            continue;
                        const p = l.split("\t");
                        out.push({ kind: p[0], dir: p[1] || "", rice: p[2] || "",
                                   when: root.when(p[3] || ""), why: root.why(p[0], p[4] || "") });
                    }
                    root.copies = out;
                }
            }
        }

        Process {
            id: action

            property string label
            stdout: StdioCollector {
                onStreamFinished: {
                    root.busy = false;
                    root.statusLine = text.trim().endsWith("BITE_OK") ? action.label : qsTr("That didn't work, nothing was changed");
                    root.refresh();
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spacing.medium
            text: root.statusLine || qsTr("Copies made for you: how each desktop was when you last left it, and one before every switch. Load puts it on your screen. Keep makes it your last save.")
            color: root.statusLine ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
            wrapMode: Text.WordWrap
        }

        StyledText {
            visible: root.copies.length === 0
            Layout.fillWidth: true
            text: qsTr("No auto saves yet — they appear the first time you switch rice")
            color: Colours.palette.m3outline
        }

        Repeater {
            model: root.copies

            ConnectedRect {
                id: copyRow

                required property var modelData
                required property int index
                readonly property bool known: modelData.rice !== ""
                readonly property bool confirming: root.confirmDir === modelData.dir

                first: index === 0
                last: index === root.copies.length - 1
                Layout.fillWidth: true
                implicitHeight: copyLayout.implicitHeight + Tokens.padding.medium * 2

                RowLayout {
                    id: copyLayout

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: Tokens.padding.largeIncreased
                    spacing: Tokens.spacing.medium

                    MaterialIcon {
                        text: copyRow.modelData.kind === "LAST" ? "bookmark"
                            : copyRow.modelData.kind === "CRASHED" ? "error" : "schedule"
                        color: copyRow.modelData.kind === "LAST" ? Colours.palette.m3primary
                            : copyRow.modelData.kind === "CRASHED" ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
                        fontStyle: Tokens.font.icon.medium
                        fill: 1
                    }

                    Column {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            text: (copyRow.known ? copyRow.modelData.rice : qsTr("unknown rice"))
                                + (copyRow.modelData.kind === "LAST" ? qsTr("  ·  last used")
                                   : copyRow.modelData.kind === "CRASHED" ? qsTr("  ·  crashed") : "")
                            font: Tokens.font.body.small
                            elide: Text.ElideRight
                        }

                        StyledText {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            text: copyRow.modelData.when + "   " + copyRow.modelData.why
                            color: Colours.palette.m3outline
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }
                    }

                    IconTextButton {
                        visible: copyRow.known
                        icon: "restore"
                        text: qsTr("Load")
                        type: IconTextButton.Tonal
                        disabled: root.busy
                        onClicked: {
                            root.statusLine = qsTr("Loading %1… the shell restarts in a moment").arg(copyRow.modelData.rice);
                            Quickshell.execDetached(["setsid", "-f", "bash", "-c",
                                "DOTS_SRC=" + root.shq(copyRow.modelData.dir)
                                + " \"$HOME/.config/glitch/bin/dots-switch.sh\" " + root.shq(copyRow.modelData.rice)
                                + " >/dev/null 2>&1"]);
                        }
                    }

                    IconTextButton {
                        visible: copyRow.known
                        icon: "save"
                        text: copyRow.confirming ? qsTr("Replace?") : qsTr("Keep")
                        type: copyRow.confirming ? IconTextButton.Filled : IconTextButton.Tonal
                        disabled: root.busy
                        onClicked: {
                            if (!copyRow.confirming) {
                                root.confirmDir = copyRow.modelData.dir;
                                return;
                            }
                            root.confirmDir = "";
                            root.busy = true;
                            action.label = qsTr("Saved as your %1").arg(copyRow.modelData.rice);
                            root.statusLine = action.label + " …";
                            action.command = ["bash", "-c",
                                "~/.config/glitch/bin/rice promote " + root.shq(copyRow.modelData.dir) + " "
                                + root.shq(copyRow.modelData.rice) + " -m " + root.shq("from auto save " + copyRow.modelData.when) + " && echo BITE_OK"];
                            action.running = true;
                        }
                    }
                }
            }
        }
    }
}
