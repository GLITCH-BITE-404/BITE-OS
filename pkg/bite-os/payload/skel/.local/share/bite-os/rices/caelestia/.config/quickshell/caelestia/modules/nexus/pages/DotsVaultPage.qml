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

    title: qsTr("Save & go back")
    isSubPage: true

    property var saves: []
    property string statusLine: ""
    property bool busy: false
    property bool confirmBack: false

    function when(s: string): string {
        const b = (s || "").split("-");
        return (b.length === 2 && b[0].length === 8 && b[1].length >= 4)
            ? (b[0].slice(4, 6) + "/" + b[0].slice(6, 8) + " " + b[1].slice(0, 2) + ":" + b[1].slice(2, 4))
            : "";
    }

    function shq(s: string): string {
        return "'" + String(s).replace(/'/g, "'\\''") + "'";
    }

    function refresh(): void {
        if (!lister.running)
            lister.running = true;
    }

    function load(from: string): void {
        root.statusLine = qsTr("Loading… the shell restarts in a moment");
        Quickshell.execDetached(["setsid", "-f", "bash", "-c",
            from + " \"$HOME/.config/glitch/bin/dots-switch.sh\" \"$(cat ~/.local/share/bite-os/rices/.active)\" >/dev/null 2>&1"]);
    }

    function run(label: string, cmd: string): void {
        if (root.busy)
            return;
        root.busy = true;
        root.statusLine = label + " …";
        action.label = label;
        action.command = ["bash", "-c", "{ " + cmd + "\n} 2>&1 && echo BITE_OK"];
        action.running = true;
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Process {
            id: lister

            running: true
            command: ["bash", "-c", "~/.config/glitch/bin/rice vaultlist"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const out = [];
                    for (const l of text.trim().split("\n")) {
                        if (!l)
                            continue;
                        const p = l.split("\t");
                        out.push({ kind: p[0], id: p[1] || "", when: root.when(p[2] || ""), label: p[3] || "" });
                    }
                    root.saves = out;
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
            text: root.statusLine || qsTr("A save is a copy of your desktop's settings: keybinds, bar, theme, widgets and lock screen. It does not include your personal files, your apps, or which wallpaper is set.")
            color: root.statusLine ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
            wrapMode: Text.WordWrap
        }

        RowButton {
            first: true
            icon: "save"
            text: qsTr("Save my desktop")
            subtext: qsTr("Keeps it how it is now. Your older saves stay below")
            disabled: root.busy
            onClicked: root.run(qsTr("Saved"),
                "~/.config/glitch/bin/rice save \"$(cat ~/.local/share/bite-os/rices/.active)\" --force")
        }

        RowButton {
            last: true
            icon: "undo"
            text: root.confirmBack ? qsTr("Click again to go back") : qsTr("Go back to my last save")
            subtext: qsTr("Undoes what you changed since then. A copy goes to Auto saves")
            disabled: root.busy || !root.saves.some(s => s.kind === "CUR")
            onClicked: {
                if (!root.confirmBack) {
                    root.confirmBack = true;
                    return;
                }
                root.confirmBack = false;
                root.load("DOTS_FROM_VAULT=1");
            }
        }

        SectionHeader {
            text: qsTr("My saves")
        }

        StyledText {
            visible: root.saves.length === 0
            Layout.fillWidth: true
            text: qsTr("No saves yet")
            color: Colours.palette.m3outline
        }

        Repeater {
            model: root.saves

            ConnectedRect {
                id: saveRow

                required property var modelData
                required property int index
                readonly property bool isCur: modelData.kind === "CUR"

                first: index === 0
                last: index === root.saves.length - 1
                Layout.fillWidth: true
                implicitHeight: saveLayout.implicitHeight + Tokens.padding.medium * 2

                RowLayout {
                    id: saveLayout

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: Tokens.padding.largeIncreased
                    spacing: Tokens.spacing.medium

                    MaterialIcon {
                        text: saveRow.isCur ? "verified" : "history"
                        color: saveRow.isCur ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
                        fontStyle: Tokens.font.icon.medium
                        fill: 1
                    }

                    Column {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            text: saveRow.modelData.label || (saveRow.isCur ? qsTr("current save") : qsTr("unnamed save"))
                            font: Tokens.font.body.small
                            elide: Text.ElideRight
                        }

                        StyledText {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            text: saveRow.modelData.when + "   " + (saveRow.isCur ? qsTr("your last save") : saveRow.modelData.id)
                            color: Colours.palette.m3outline
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }
                    }

                    IconTextButton {
                        visible: !saveRow.isCur
                        icon: "restore"
                        text: qsTr("Load")
                        type: IconTextButton.Tonal
                        disabled: root.busy
                        onClicked: root.load("DOTS_SRC=\"$HOME/.local/share/bite-os/rices/_replaced/\"" + root.shq(saveRow.modelData.id))
                    }
                }
            }
        }
    }
}
