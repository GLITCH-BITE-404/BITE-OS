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

    title: root.look ? root.look.name : qsTr("Share")
    isSubPage: true

    property var looks: []
    property var online: []
    property string onlineNote: ""
    property string opened: ""
    readonly property string site: "https://bite-os.github.io"
    property int others: 0
    property bool canUndo: false
    property bool busy: false
    property bool listed: false
    property string lookName: ""
    property string link: ""
    property string statusLine: ""
    property var look: null
    property string view: "all"
    property var picked: []
    property bool removing: false
    property var shots: ["desktop", "bar", "lock", "terminal"]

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

    function refresh(): void {
        if (!lister.running)
            lister.running = true;
    }

    function run(line: string, args: var): void {
        root.busy = true;
        root.statusLine = line;
        runner.command = ["setsid", "-w", "/usr/bin/rice", ...args];
        runner.running = true;
    }

    function show(look: var): void {
        root.view = "all";
        root.picked = look.keys.slice();
        root.removing = false;
        root.statusLine = "";
        root.look = look;
        flickable.contentY = -flickable.topMargin;
    }

    function fileUrl(path: string): string {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    function flip(list: var, key: string): var {
        return list.indexOf(key) >= 0 ? list.filter(k => k !== key) : list.concat([key]);
    }

    component Chip: TextButton {
        property bool on

        type: on ? TextButton.Filled : TextButton.Tonal
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Process {
            id: lister

            running: true
            command: ["/usr/bin/rice", "looks"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const out = [];
                    let wanted = "";
                    for (const l of text.trim().split("\n")) {
                        const p = l.split("\t");
                        if (p[0] === "UNDO")
                            root.canUndo = p[1] === "1";
                        else if (p[0] === "OTHER")
                            root.others = parseInt(p[1]) || 0;
                        else if (p[0] === "OPEN")
                            wanted = p[1];
                        else if (p.length >= 4)
                            out.push({ file: p[0], name: p[1], preview: p[4] || "", keys: (p[5] || "").split(",").filter(k => root.partNames[k]), pics: JSON.parse(p[6] || "{}") });
                    }
                    root.looks = out;
                    root.listed = true;
                    const hit = out.find(l => l.file === wanted && wanted !== root.opened);
                    if (hit) {
                        root.opened = wanted;
                        root.show(hit);
                    }
                }
            }
        }

        Process {
            id: seeker

            running: true
            command: ["/usr/bin/rice", "online"]
            stdout: StdioCollector {
                onStreamFinished: root.online = text.trim().split("\n").map(l => l.split("\t")).filter(p => p.length === 4).map(p => ({ id: p[0], name: p[1], author: p[2], preview: p[3] }))
            }
            stderr: StdioCollector {
                id: seekerBad
            }
            onExited: code => root.onlineNote = code === 0 ? qsTr("None for caelestia yet, yours could be the first") : seekerBad.text.trim().split("\n").pop()
        }

        Process {
            id: runner

            stdout: StdioCollector {
                id: said
            }
            stderr: StdioCollector {
                id: complained
            }
            onExited: code => {
                const kind = runner.command[3];
                const bad = complained.text.trim().split("\n").pop();
                root.busy = false;
                if (code !== 0)
                    root.statusLine = bad || qsTr("That didn't work, try again");
                else if (kind === "share")
                    root.statusLine = qsTr("Done, it's in your Downloads folder. Open it below, look through the pictures, then press Copy file and paste it in a chat");
                else if (kind === "try")
                    root.statusLine = qsTr("It's on");
                else if (kind === "get")
                    root.statusLine = said.text.trim().split("\n").pop();
                else
                    root.statusLine = kind === "undo-look" ? qsTr("It's back how it was") : qsTr("Moved to the trash");
                if (kind === "remove-look" && code === 0)
                    root.look = null;
                root.refresh();
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spacing.medium
            visible: text !== ""
            text: root.statusLine || (root.look ? "" : qsTr("Makes one file with your whole look: wallpaper, colours, bar, launcher, widgets, lock screen, window style, terminal and effects. You pick what gets photographed, your open windows are never in it. Your clipboard, notes, location and keybinds are never in it."))
            color: root.statusLine ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
            wrapMode: Text.WordWrap
        }

        RowButton {
            Layout.bottomMargin: Tokens.spacing.medium
            visible: root.canUndo
            first: true
            last: true
            icon: "undo"
            text: qsTr("Undo the look I tried")
            subtext: qsTr("Puts the parts you changed back how they were")
            disabled: root.busy
            onClicked: root.run(qsTr("Putting it back…"), ["undo-look"])
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.look !== null
            spacing: Tokens.spacing.medium

            Flow {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                IconTextButton {
                    icon: "arrow_back"
                    text: qsTr("All looks")
                    type: IconTextButton.Text
                    onClicked: {
                        root.look = null;
                        root.statusLine = "";
                    }
                }

                Repeater {
                    model: root.look ? ["all"].concat(Object.keys(root.shotNames).filter(k => root.look.pics[k])) : []

                    Chip {
                        required property string modelData

                        on: root.view === modelData
                        text: modelData === "all" ? qsTr("Everything") : root.shotNames[modelData]
                        onClicked: root.view = modelData
                    }
                }
            }

            StyledClippingRect {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Math.min(root.cappedWidth, Math.max(320, root.height * 0.45) * 16 / 9)
                Layout.preferredHeight: width * 9 / 16
                radius: Tokens.rounding.large
                color: Colours.palette.m3surfaceContainerLowest

                Image {
                    anchors.fill: parent
                    asynchronous: true
                    fillMode: Image.PreserveAspectFit
                    source: root.look ? "file://" + (root.look.pics[root.view] || root.look.preview) : ""
                }
            }

            StyledText {
                text: qsTr("What do you want from it?")
                font: Tokens.font.body.small
            }

            Flow {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                Repeater {
                    model: root.look ? root.look.keys : []

                    Chip {
                        required property string modelData

                        on: root.picked.indexOf(modelData) >= 0
                        text: root.partNames[modelData]
                        onClicked: root.picked = root.flip(root.picked, modelData)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                TextButton {
                    text: qsTr("Put it on")
                    disabled: root.busy || root.picked.length === 0
                    onClicked: root.run(qsTr("Putting it on…"), ["try", "--yes", "--only", root.picked.join(","), root.look.file])
                }

                TextButton {
                    type: TextButton.Tonal
                    text: qsTr("Copy file")
                    onClicked: {
                        Quickshell.execDetached(["wl-copy", "-t", "text/uri-list", root.fileUrl(root.look.file) + "\r\n"]);
                        root.statusLine = qsTr("Copied, now paste it in a chat with Ctrl+V");
                    }
                }

                TextButton {
                    type: TextButton.Tonal
                    text: qsTr("Open folder")
                    onClicked: Quickshell.execDetached(["xdg-open", root.look.file.replace(/\/[^\/]*$/, "")])
                }

                TextButton {
                    type: TextButton.Tonal
                    text: qsTr("Put on site")
                    onClicked: {
                        Quickshell.execDetached(["xdg-open", root.look.file.replace(/\/[^\/]*$/, "")]);
                        Quickshell.execDetached(["xdg-open", root.site + "/share.html"]);
                        root.statusLine = qsTr("Drop the file on the page that just opened");
                    }
                }

                TextButton {
                    type: TextButton.Text
                    text: root.removing ? qsTr("Really remove?") : qsTr("Remove")
                    disabled: root.busy
                    onClicked: {
                        if (root.removing)
                            root.run(qsTr("Removing…"), ["remove-look", root.look.file]);
                        root.removing = !root.removing;
                    }
                }
            }
        }

        GridLayout {
            id: grid

            readonly property real tile: (root.cappedWidth - columnSpacing * (columns - 1)) / columns

            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spacing.medium
            visible: root.look === null && root.looks.length > 0
            columns: 3
            columnSpacing: Tokens.spacing.small
            rowSpacing: Tokens.spacing.small

            Repeater {
                model: root.looks

                StyledClippingRect {
                    id: tile

                    required property var modelData

                    Layout.preferredWidth: grid.tile
                    Layout.preferredHeight: grid.tile * 9 / 16 + tileName.implicitHeight + Tokens.padding.small * 2
                    radius: Tokens.rounding.large
                    color: Colours.tPalette.m3surfaceContainerHigh

                    Image {
                        width: parent.width
                        height: width * 9 / 16
                        asynchronous: true
                        sourceSize.width: 480
                        fillMode: Image.PreserveAspectCrop
                        source: tile.modelData.preview ? "file://" + tile.modelData.preview : ""
                    }

                    StyledText {
                        id: tileName

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: Tokens.padding.small
                        horizontalAlignment: Text.AlignHCenter
                        text: tile.modelData.name
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }

                    StateLayer {
                        onClicked: root.show(tile.modelData)
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spacing.medium
            visible: root.look === null && (root.looks.length === 0 || root.others > 0)
            text: (!root.listed ? qsTr("Looking for looks…") : root.looks.length === 0 ? qsTr("No looks here yet. Paste a link below, or put a .bitelook file in your Downloads folder. ") : "") + (root.others > 0 ? qsTr("%1 more for serpantinum, switch with Super+Esc to see them").arg(root.others) : "")
            color: Colours.palette.m3outline
            font: Tokens.font.label.small
            wrapMode: Text.WordWrap
        }

        SectionHeader {
            visible: root.look === null
            text: qsTr("From the BITE-OS site")
        }

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spacing.medium
            visible: root.look === null && root.online.length === 0
            text: seeker.running ? qsTr("Looking on the site…") : root.onlineNote
            color: Colours.palette.m3outline
            font: Tokens.font.label.small
            wrapMode: Text.WordWrap
        }

        GridLayout {
            id: onlineGrid

            readonly property real tile: (root.cappedWidth - columnSpacing * (columns - 1)) / columns

            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spacing.medium
            visible: root.look === null && root.online.length > 0
            columns: 3
            columnSpacing: Tokens.spacing.small
            rowSpacing: Tokens.spacing.small

            Repeater {
                model: root.online

                StyledClippingRect {
                    id: onlineTile

                    required property var modelData

                    Layout.preferredWidth: onlineGrid.tile
                    Layout.preferredHeight: onlineGrid.tile * 9 / 16 + onlineName.implicitHeight + Tokens.padding.small * 2
                    radius: Tokens.rounding.large
                    color: Colours.tPalette.m3surfaceContainerHigh

                    Image {
                        width: parent.width
                        height: width * 9 / 16
                        asynchronous: true
                        sourceSize.width: 480
                        fillMode: Image.PreserveAspectCrop
                        source: onlineTile.modelData.preview ? "file://" + onlineTile.modelData.preview : ""
                    }

                    StyledText {
                        id: onlineName

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: Tokens.padding.small
                        horizontalAlignment: Text.AlignHCenter
                        text: qsTr("%1 by %2").arg(onlineTile.modelData.name).arg(onlineTile.modelData.author)
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }

                    StateLayer {
                        onClicked: {
                            if (!root.busy)
                                root.run(qsTr("Getting %1…").arg(onlineTile.modelData.name), ["get", "bite-os://look/" + onlineTile.modelData.id]);
                        }
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.look === null
            spacing: Tokens.spacing.extraSmall / 2

            SectionHeader {
                text: qsTr("Download a look")
            }

            TextFieldRow {
                first: true
                label: qsTr("Link")
                placeholderText: qsTr("https://…")
                maximumLength: 2000
                onValueEdited: v => root.link = v
            }

            RowButton {
                last: true
                icon: "download"
                text: qsTr("Download")
                subtext: qsTr("It's checked and cleaned first, and nothing changes until you put it on")
                disabled: root.busy || root.link.trim() === ""
                onClicked: root.run(qsTr("Downloading and checking it…"), ["get", root.link.trim()])
            }

            SectionHeader {
                text: qsTr("Share yours")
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
                onClicked: root.run(qsTr("Taking the pictures, don't touch anything for a few seconds…"), ["share", "--pictures", root.shots.join(",") || "none", root.lookName.trim() || "my-look"])
            }
        }
    }
}
