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

    title: qsTr("Share")
    isSubPage: true

    property var looks: []
    property bool canUndo: false
    property bool busy: false
    property string lookName: ""
    property string statusLine: ""
    property string confirmFile: ""

    function shq(s: string): string {
        return "'" + String(s).replace(/'/g, "'\\''") + "'";
    }

    function refresh(): void {
        if (!lister.running)
            lister.running = true;
    }

    function detached(cmd: string): void {
        root.busy = true;
        root.statusLine = qsTr("Working… the shell restarts in a moment");
        unlock.restart();
        Quickshell.execDetached(["setsid", "-f", "bash", "-c",
            "out=$(" + cmd + " 2>&1) || notify-send -a BITE-OS 'That did not work' \"$(tail -n 1 <<< \"$out\")\""]);
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Timer {
            id: unlock

            interval: 20000
            onTriggered: {
                root.busy = false;
                root.statusLine = "";
                root.refresh();
            }
        }

        Process {
            id: lister

            running: true
            command: ["/usr/bin/rice", "looks"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const out = [];
                    for (const l of text.trim().split("\n")) {
                        const p = l.split("\t");
                        if (p[0] === "UNDO")
                            root.canUndo = p[1] === "1";
                        else if (p.length >= 4)
                            out.push({ file: p[0], name: p[1], desktop: p[2], parts: p[3] });
                    }
                    root.looks = out;
                }
            }
        }

        Process {
            id: sharer

            stdout: StdioCollector {
                id: shareOut
            }
            onExited: code => {
                root.busy = false;
                root.statusLine = code === 0 ? qsTr("Done, the file is in your Downloads folder") : qsTr("That didn't work, try again");
                root.refresh();
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spacing.medium
            text: root.statusLine || qsTr("Makes one small file with your colours, bar, widgets and wallpaper. Your clipboard, notes, location and keybinds are never in it.")
            color: root.statusLine ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
            wrapMode: Text.WordWrap
        }

        TextFieldRow {
            first: true
            label: qsTr("Name")
            placeholderText: qsTr("my look")
            maximumLength: 40
            onValueEdited: v => root.lookName = v
        }

        RowButton {
            last: true
            icon: "share"
            text: qsTr("Share my look")
            subtext: qsTr("Saves the file to your Downloads folder")
            disabled: root.busy
            onClicked: {
                root.busy = true;
                root.statusLine = qsTr("Making the file…");
                sharer.command = ["/usr/bin/rice", "share", root.lookName.trim() || "my-look"];
                sharer.running = true;
            }
        }

        SectionHeader {
            text: qsTr("Try a look")
        }

        RowButton {
            visible: root.canUndo
            first: true
            last: true
            icon: "undo"
            text: qsTr("Undo the look I tried")
            subtext: qsTr("Puts your desktop back how it was")
            disabled: root.busy
            onClicked: root.detached("/usr/bin/rice undo-look")
        }

        StyledText {
            visible: root.looks.length === 0
            Layout.fillWidth: true
            text: qsTr("Put a .bitelook file in your Downloads folder and it shows up here")
            color: Colours.palette.m3outline
            wrapMode: Text.WordWrap
        }

        Repeater {
            model: root.looks

            RowButton {
                required property var modelData
                required property int index
                readonly property bool confirming: root.confirmFile === modelData.file

                first: index === 0
                last: index === root.looks.length - 1
                icon: "palette"
                text: confirming ? qsTr("Click again to try %1").arg(modelData.name) : modelData.name
                subtext: modelData.desktop + ": " + modelData.parts
                disabled: root.busy
                onClicked: {
                    if (!confirming) {
                        root.confirmFile = modelData.file;
                        return;
                    }
                    root.confirmFile = "";
                    root.detached("/usr/bin/rice try --yes " + root.shq(modelData.file));
                }
            }
        }

        RowButton {
            Layout.topMargin: Tokens.spacing.medium
            first: true
            last: true
            icon: "refresh"
            text: qsTr("Look again")
            disabled: root.busy
            onClicked: root.refresh()
        }
    }
}
