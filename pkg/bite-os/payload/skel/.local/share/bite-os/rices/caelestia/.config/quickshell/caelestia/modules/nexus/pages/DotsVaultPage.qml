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

    title: qsTr("Vault")
    isSubPage: true

    property var saves: []
    property string statusLine: ""
    property bool busy: false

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

    function run(label: string, cmd: string): void {
        if (root.busy)
            return;
        root.busy = true;
        root.statusLine = label + " …";
        action.label = label;
        action.command = ["bash", "-c", cmd];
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
                    root.statusLine = action.label + " — done";
                    root.refresh();
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spacing.medium
            text: root.statusLine || qsTr("The vault keeps a known-good copy of each rice. Only you write it — switching rices never does — and the watchdog falls back to it if a rice fails to start.")
            color: root.statusLine ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
            wrapMode: Text.WordWrap
        }

        RowButton {
            first: true
            last: true
            icon: "save"
            text: qsTr("Save this rice")
            subtext: qsTr("Make the current setup the vault copy (the old one stays below)")
            disabled: root.busy
            onClicked: root.run(qsTr("Saved rice"),
                "~/.config/glitch/bin/rice save \"$(cat ~/.local/share/bite-os/rices/.active)\" --force")
        }

        SectionHeader {
            text: qsTr("Saved states")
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
                            text: saveRow.modelData.when + "   " + (saveRow.isCur ? qsTr("in the vault now") : saveRow.modelData.id)
                            color: Colours.palette.m3outline
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }
                    }

                    IconTextButton {
                        visible: !saveRow.isCur
                        icon: "restore"
                        text: qsTr("Restore")
                        type: IconTextButton.Tonal
                        disabled: root.busy
                        onClicked: root.run(qsTr("Restored %1").arg(saveRow.modelData.id),
                            "~/.config/glitch/bin/rice restore " + root.shq(saveRow.modelData.id))
                    }
                }
            }
        }
    }
}
