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
    property string removeFile: ""
    property var picked: []
    property var shots: ["desktop", "bar", "lock", "terminal"]
    property string viewFile: ""
    property string viewKey: ""
    property int others: 0

    readonly property var shotNames: ({
        desktop: qsTr("Desktop"),
        bar: qsTr("Bar"),
        lock: qsTr("Lock screen"),
        login: qsTr("Login"),
        terminal: qsTr("Terminal"),
        launcher: qsTr("Launcher")
    })

    readonly property var partNames: ({
        wallpaper: qsTr("Wallpaper"),
        colours: qsTr("Colours"),
        bar: qsTr("Bar and menus"),
        widgets: qsTr("Desktop widgets"),
        lock: qsTr("Lock screen"),
        windows: qsTr("Window style"),
        terminal: qsTr("Terminal"),
        effects: qsTr("Effects")
    })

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
                        else if (p[0] === "OTHER")
                            root.others = parseInt(p[1]) || 0;
                        else if (p.length >= 4)
                            out.push({ file: p[0], name: p[1], desktop: p[2], parts: p[3], preview: p[4] || "", keys: (p[5] || "").split(",").filter(k => root.partNames[k]), pics: JSON.parse(p[6] || "{}") });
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
                root.statusLine = code === 0 ? qsTr("Done, it's in your Downloads folder. Click the picture below and look through all of them before you send it") : qsTr("That didn't work, try again");
                root.refresh();
            }
        }

        Process {
            id: remover

            onExited: code => {
                root.statusLine = code === 0 ? qsTr("Moved to the trash") : qsTr("Couldn't remove it");
                root.refresh();
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spacing.medium
            text: root.statusLine || qsTr("Makes one file with your whole look: wallpaper, colours, bar, launcher, widgets, lock screen, window style, terminal and effects. You pick what gets photographed, your open windows are never in it. Your clipboard, notes, location and keybinds are never in it.")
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

        ConnectedRect {
            Layout.fillWidth: true
            implicitHeight: shotLayout.implicitHeight + Tokens.padding.medium * 2

            ColumnLayout {
                id: shotLayout

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: Tokens.padding.largeIncreased
                anchors.rightMargin: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.small

                StyledText {
                    text: qsTr("What should be in the pictures?")
                    font: Tokens.font.body.small
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    Repeater {
                        model: ["desktop", "bar", "lock", "terminal", "launcher"]

                        TextButton {
                            required property string modelData
                            readonly property bool on: root.shots.indexOf(modelData) >= 0

                            type: on ? TextButton.Filled : TextButton.Tonal
                            text: root.shotNames[modelData]
                            disabled: root.busy
                            onClicked: root.shots = on ? root.shots.filter(k => k !== modelData) : root.shots.concat([modelData])
                        }
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: root.shots.indexOf("launcher") >= 0
                    text: qsTr("The launcher shows which apps you have")
                    color: Colours.palette.m3outline
                    font: Tokens.font.label.small
                }
            }
        }

        RowButton {
            last: true
            icon: "share"
            text: qsTr("Share my look")
            subtext: qsTr("Saves the file to your Downloads folder")
            disabled: root.busy
            onClicked: {
                root.busy = true;
                root.statusLine = qsTr("Taking the pictures, don't touch anything for a few seconds…");
                sharer.command = ["/usr/bin/rice", "share", "--pictures", root.shots.join(",") || "none", root.lookName.trim() || "my-look"];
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

            ConnectedRect {
                id: card

                required property var modelData
                required property int index
                readonly property bool viewing: root.viewFile === modelData.file
                readonly property var pages: ["all"].concat(Object.keys(root.shotNames).filter(k => modelData.pics[k]))
                readonly property string shown: viewing && root.viewKey !== "all" && modelData.pics[root.viewKey] ? modelData.pics[root.viewKey] : modelData.preview
                readonly property bool confirming: root.confirmFile === modelData.file
                readonly property bool removing: root.removeFile === modelData.file

                Layout.fillWidth: true
                first: index === 0
                last: index === root.looks.length - 1
                implicitHeight: cardLayout.implicitHeight + Tokens.padding.medium * 2

                ColumnLayout {
                    id: cardLayout

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Tokens.padding.medium
                    spacing: Tokens.spacing.medium

                    GridLayout {
                        Layout.fillWidth: true
                        columns: card.viewing ? 1 : 2
                        columnSpacing: Tokens.spacing.medium
                        rowSpacing: Tokens.spacing.medium

                        Flow {
                            Layout.fillWidth: true
                            visible: card.viewing
                            spacing: Tokens.spacing.small

                            Repeater {
                                model: card.viewing ? card.pages : []

                                TextButton {
                                    required property string modelData

                                    type: root.viewKey === modelData ? TextButton.Filled : TextButton.Tonal
                                    text: modelData === "all" ? qsTr("Everything") : root.shotNames[modelData]
                                    onClicked: root.viewKey = modelData
                                }
                            }

                            TextButton {
                                type: TextButton.Text
                                text: qsTr("Close")
                                onClicked: root.viewFile = ""
                            }
                        }

                        StyledClippingRect {
                            Layout.preferredWidth: card.viewing ? cardLayout.width : cardLayout.width * 0.56
                            Layout.preferredHeight: width * 9 / 16
                            visible: card.modelData.preview !== ""
                            radius: Tokens.rounding.large
                            color: Colours.palette.m3surfaceContainerLowest

                            Image {
                                anchors.fill: parent
                                asynchronous: true
                                fillMode: Image.PreserveAspectCrop
                                source: card.shown ? "file://" + card.shown : ""
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (card.viewing) {
                                        root.viewKey = card.pages[(card.pages.indexOf(root.viewKey) + 1) % card.pages.length];
                                        return;
                                    }
                                    root.viewKey = "all";
                                    root.viewFile = card.modelData.file;
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Tokens.spacing.small

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    text: card.modelData.name
                                    font: Tokens.font.body.small
                                    elide: Text.ElideRight
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    text: card.modelData.desktop
                                    color: Colours.palette.m3outline
                                    font: Tokens.font.label.small
                                    elide: Text.ElideRight
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: card.modelData.keys.map(k => root.partNames[k]).join(", ")
                                color: Colours.palette.m3onSurfaceVariant
                                font: Tokens.font.label.small
                                wrapMode: Text.WordWrap
                            }

                            TextButton {
                                text: card.confirming ? qsTr("Put it on") : qsTr("Try it")
                                disabled: root.busy || card.confirming && root.picked.length === 0
                                onClicked: {
                                    root.removeFile = "";
                                    if (!card.confirming) {
                                        root.picked = card.modelData.keys.slice();
                                        root.confirmFile = card.modelData.file;
                                        return;
                                    }
                                    root.confirmFile = "";
                                    root.detached("/usr/bin/rice try --yes --only " + root.shq(root.picked.join(",")) + " " + root.shq(card.modelData.file));
                                }
                            }

                            TextButton {
                                type: TextButton.Text
                                text: card.removing ? qsTr("Really remove?") : qsTr("Remove")
                                disabled: root.busy
                                onClicked: {
                                    root.confirmFile = "";
                                    if (!card.removing) {
                                        root.removeFile = card.modelData.file;
                                        return;
                                    }
                                    root.removeFile = "";
                                    remover.command = ["/usr/bin/rice", "remove-look", card.modelData.file];
                                    remover.running = true;
                                }
                            }
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        Layout.leftMargin: Tokens.padding.small
                        visible: card.confirming
                        text: qsTr("Turn off what you want to keep from your own look")
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.label.small
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        visible: card.confirming
                        columns: 2
                        columnSpacing: Tokens.spacing.extraSmall
                        rowSpacing: Tokens.spacing.extraSmall

                        Repeater {
                            model: card.confirming ? card.modelData.keys : []

                            ToggleRow {
                                required property string modelData

                                Layout.preferredWidth: 1
                                text: root.partNames[modelData]
                                checked: root.picked.indexOf(modelData) >= 0
                                onToggled: root.picked = checked ? root.picked.concat([modelData]) : root.picked.filter(k => k !== modelData)
                            }
                        }
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.small
            visible: root.others > 0
            text: qsTr("%1 more for serpantinum. Switch with Super+Esc to see them").arg(root.others)
            color: Colours.palette.m3outline
            font: Tokens.font.label.small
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
