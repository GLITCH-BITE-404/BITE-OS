import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../"
import "../reusables"

Item {
    id: shareRoot
    required property var rootObj
    required property int tabIndex
    property int subTabIndex: 0

    anchors.fill: parent
    visible: rootObj.currentTab === tabIndex && rootObj.currentSubTab === subTabIndex

    BiteSearch { targetItem: shareRoot; rootObj: shareRoot.rootObj; title: "Share my look"; description: "Send your whole look to someone, or try theirs"; searchKeywords: "bite bite-os rice theme look export import" }
    BiteSearch { targetItem: shareRoot; rootObj: shareRoot.rootObj; title: "Download a look"; description: "Get a look from a link"; searchKeywords: "bite bite-os rice theme look link url import" }

    opacity: visible ? 1.0 : 0.0
    property real slideY: visible ? 0 : rootObj.s(10)

    Behavior on slideY { NumberAnimation { duration: 250; easing.type: Easing.OutQuart } }
    transform: Translate { y: slideY }
    Behavior on opacity { NumberAnimation { duration: 250 } }

    readonly property var partNames: ({
        wallpaper: "Wallpaper",
        colours: "Colours",
        bar: "Bar and menus",
        widgets: "Desktop widgets",
        lock: "Lock screen",
        windows: "Window style",
        terminal: "Terminal",
        effects: "Effects"
    })
    readonly property var shotNames: ({
        desktop: "Desktop",
        bar: "Bar",
        lock: "Lock screen",
        login: "Login",
        terminal: "Terminal",
        launcher: "Launcher"
    })
    property string lookName: ""
    property string link: ""
    property string statusLine: ""
    property bool canUndo: false
    property bool busy: false
    property bool loaded: false
    property int others: 0
    property var looks: []
    property var online: []
    property string onlineNote: ""
    property string opened: ""
    readonly property string site: "https://bite-os.github.io"
    property var look: null
    property string view: "all"
    property var picked: []
    property var shots: ["desktop", "bar", "lock", "terminal"]

    function refresh() { listProc.running = true; if (visible && online.length === 0) onlineProc.running = true; }
    onVisibleChanged: if (visible) refresh()
    Component.onCompleted: refresh()

    function fileUrl(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/"); }

    function flip(list, key) { return list.indexOf(key) >= 0 ? list.filter(k => k !== key) : list.concat([key]); }

    function show(look) {
        shareRoot.view = "all";
        shareRoot.picked = look.keys.slice();
        shareRoot.statusLine = "";
        shareRoot.look = look;
    }

    function run(line, args) {
        if (shareRoot.busy) return;
        shareRoot.busy = true;
        shareRoot.statusLine = line;
        runner.command = ["setsid", "-w", "/usr/bin/rice"].concat(args);
        runner.running = true;
    }

    Process {
        id: listProc
        running: false
        command: ["/usr/bin/rice", "looks"]
        stdout: StdioCollector {
            onStreamFinished: {
                let out = [], wanted = "";
                for (const l of (this.text || "").trim().split("\n")) {
                    let p = l.split("\t");
                    if (p[0] === "UNDO") shareRoot.canUndo = p[1] === "1";
                    else if (p[0] === "OTHER") shareRoot.others = parseInt(p[1]) || 0;
                    else if (p[0] === "OPEN") wanted = p[1];
                    else if (p.length >= 4) out.push({ file: p[0], name: p[1], preview: p[4] || "", keys: (p[5] || "").split(",").filter(k => shareRoot.partNames[k]), pics: JSON.parse(p[6] || "{}") });
                }
                shareRoot.looks = out;
                shareRoot.loaded = true;
                let hit = out.find(l => l.file === wanted && wanted !== shareRoot.opened);
                if (hit) {
                    shareRoot.opened = wanted;
                    shareRoot.show(hit);
                }
            }
        }
    }

    Process {
        id: onlineProc
        command: ["/usr/bin/rice", "online"]
        stdout: StdioCollector {
            onStreamFinished: shareRoot.online = (this.text || "").trim().split("\n").map(l => l.split("\t")).filter(p => p.length === 4).map(p => ({ id: p[0], name: p[1], author: p[2], preview: p[3] }))
        }
        stderr: StdioCollector { id: onlineBad }
        onExited: (code) => shareRoot.onlineNote = code === 0 ? "None for serpantinum yet, yours could be the first" : onlineBad.text.trim().split("\n").pop()
    }

    Process {
        id: runner
        running: false
        stdout: StdioCollector { id: said }
        stderr: StdioCollector { id: complained }
        onExited: (code) => {
            let kind = runner.command[3];
            shareRoot.busy = false;
            if (code !== 0) shareRoot.statusLine = complained.text.trim().split("\n").pop() || "That didn't work, try again";
            else if (kind === "share") shareRoot.statusLine = "Done, it's in your Downloads folder. Open it, look through the pictures, then press Copy file and paste it in a chat";
            else if (kind === "try") shareRoot.statusLine = "It's on";
            else if (kind === "get") shareRoot.statusLine = said.text.trim().split("\n").pop();
            else shareRoot.statusLine = kind === "undo-look" ? "It's back how it was" : "Moved to the trash";
            if (kind === "remove-look" && code === 0) shareRoot.look = null;
            shareRoot.refresh();
        }
    }

    component Label: Text {
        font.family: ThemeBackend.fontFamily
        font.pixelSize: rootObj.s(11)
        color: ThemeBackend.subtext0
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }

    component Chip: Rectangle {
        id: chip
        property string text: ""
        property bool on: false
        signal clicked
        width: chipText.implicitWidth + rootObj.s(24)
        height: rootObj.s(28)
        radius: ThemeBackend.borderRadius
        color: on ? ThemeBackend.mauve : ThemeBackend.surface0
        Behavior on color { ColorAnimation { duration: 150 } }

        Text {
            id: chipText
            anchors.centerIn: parent
            text: chip.text
            font.family: ThemeBackend.fontFamily
            font.pixelSize: rootObj.s(11)
            color: chip.on ? ThemeBackend.crust : ThemeBackend.subtext0
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.rightMargin: rootObj.s(14)
        spacing: rootObj.s(10)

        RowLayout {
            Layout.fillWidth: true
            spacing: rootObj.s(10)

            Chip {
                visible: shareRoot.look !== null
                Layout.preferredWidth: width
                Layout.preferredHeight: height
                text: "󰁍 All looks"
                onClicked: { shareRoot.look = null; shareRoot.statusLine = ""; }
            }

            Text {
                Layout.fillWidth: true
                text: shareRoot.look ? shareRoot.look.name : "Share"
                font.family: ThemeBackend.fontFamily
                font.pixelSize: rootObj.s(22)
                color: ThemeBackend.text
                font.weight: Font.Bold
                elide: Text.ElideRight
            }

            FillButton {
                visible: shareRoot.canUndo
                Layout.preferredWidth: rootObj.s(100)
                Layout.preferredHeight: rootObj.s(30)
                buttonText: "Undo"
                buttonIcon: "󰕌"
                accentColor: ThemeBackend.peach
                baseColor: ThemeBackend.surface0
                hoverColor: Qt.alpha(ThemeBackend.peach, 0.15)
                textColor: ThemeBackend.peach
                filledTextColor: ThemeBackend.crust
                cornerRadius: ThemeBackend.borderRadius
                textFontSize: rootObj.s(12)
                iconFontSize: rootObj.s(15)
                fillDuration: 250
                onTriggered: shareRoot.run("Putting it back…", ["undo-look"])
            }
        }

        Label {
            visible: shareRoot.statusLine !== ""
            text: shareRoot.statusLine
            color: ThemeBackend.peach
        }

        ColumnLayout {
            visible: shareRoot.look !== null
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: rootObj.s(10)

            Flow {
                Layout.fillWidth: true
                spacing: rootObj.s(6)
                Repeater {
                    model: shareRoot.look ? ["all"].concat(Object.keys(shareRoot.shotNames).filter(k => shareRoot.look.pics[k])) : []
                    Chip {
                        required property string modelData
                        on: shareRoot.view === modelData
                        text: modelData === "all" ? "Everything" : shareRoot.shotNames[modelData]
                        onClicked: shareRoot.view = modelData
                    }
                }
            }

            Image {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 1
                asynchronous: true
                fillMode: Image.PreserveAspectFit
                source: shareRoot.look ? "file://" + (shareRoot.look.pics[shareRoot.view] || shareRoot.look.preview) : ""
            }

            Label { text: "What do you want from it?" }

            Flow {
                Layout.fillWidth: true
                spacing: rootObj.s(6)
                Repeater {
                    model: shareRoot.look ? shareRoot.look.keys : []
                    Chip {
                        required property string modelData
                        on: shareRoot.picked.indexOf(modelData) >= 0
                        text: shareRoot.partNames[modelData]
                        onClicked: shareRoot.picked = shareRoot.flip(shareRoot.picked, modelData)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: rootObj.s(12)
                spacing: rootObj.s(8)

            FillButton {
                Layout.fillWidth: true
                Layout.preferredHeight: rootObj.s(36)
                buttonText: "Put it on"
                buttonIcon: "󰏘"
                accentColor: ThemeBackend.mauve
                baseColor: ThemeBackend.surface0
                hoverColor: Qt.alpha(ThemeBackend.mauve, 0.15)
                textColor: ThemeBackend.mauve
                filledTextColor: ThemeBackend.crust
                cornerRadius: ThemeBackend.borderRadius
                textFontSize: rootObj.s(12)
                iconFontSize: rootObj.s(15)
                fillDuration: 250
                onTriggered: {
                    if (shareRoot.picked.length === 0) shareRoot.statusLine = "Pick at least one thing first";
                    else shareRoot.run("Putting it on…", ["try", "--yes", "--only", shareRoot.picked.join(","), shareRoot.look.file]);
                }
            }

            FillButton {
                Layout.preferredWidth: rootObj.s(120)
                Layout.preferredHeight: rootObj.s(36)
                buttonText: "Copy file"
                buttonIcon: "󰆏"
                accentColor: ThemeBackend.blue
                baseColor: ThemeBackend.surface0
                hoverColor: Qt.alpha(ThemeBackend.blue, 0.15)
                textColor: ThemeBackend.blue
                filledTextColor: ThemeBackend.crust
                cornerRadius: ThemeBackend.borderRadius
                textFontSize: rootObj.s(12)
                iconFontSize: rootObj.s(15)
                fillDuration: 250
                onTriggered: {
                    Quickshell.execDetached(["wl-copy", "-t", "text/uri-list", shareRoot.fileUrl(shareRoot.look.file) + "\r\n"]);
                    shareRoot.statusLine = "Copied, now paste it in a chat with Ctrl+V";
                }
            }
            FillButton {
                Layout.preferredWidth: rootObj.s(120)
                Layout.preferredHeight: rootObj.s(36)
                buttonText: "Open folder"
                buttonIcon: "󰉋"
                accentColor: ThemeBackend.green
                baseColor: ThemeBackend.surface0
                hoverColor: Qt.alpha(ThemeBackend.green, 0.15)
                textColor: ThemeBackend.green
                filledTextColor: ThemeBackend.crust
                cornerRadius: ThemeBackend.borderRadius
                textFontSize: rootObj.s(12)
                iconFontSize: rootObj.s(15)
                fillDuration: 250
                onTriggered: Quickshell.execDetached(["xdg-open", shareRoot.look.file.replace(/\/[^\/]*$/, "")])
            }
            FillButton {
                Layout.preferredWidth: rootObj.s(120)
                Layout.preferredHeight: rootObj.s(36)
                buttonText: "Put on site"
                buttonIcon: "󰕒"
                accentColor: ThemeBackend.mauve
                baseColor: ThemeBackend.surface0
                hoverColor: Qt.alpha(ThemeBackend.mauve, 0.15)
                textColor: ThemeBackend.mauve
                filledTextColor: ThemeBackend.crust
                cornerRadius: ThemeBackend.borderRadius
                textFontSize: rootObj.s(12)
                iconFontSize: rootObj.s(15)
                fillDuration: 250
                onTriggered: {
                    Quickshell.execDetached(["xdg-open", shareRoot.look.file.replace(/\/[^\/]*$/, "")]);
                    Quickshell.execDetached(["xdg-open", shareRoot.site + "/share.html"]);
                    shareRoot.statusLine = "Drop the file on the page that just opened";
                }
            }
            FillButton {
                Layout.preferredWidth: rootObj.s(160)
                Layout.preferredHeight: rootObj.s(36)
                buttonText: "Hold to remove"
                buttonIcon: "󰆴"
                accentColor: ThemeBackend.red
                baseColor: ThemeBackend.surface0
                hoverColor: Qt.alpha(ThemeBackend.red, 0.15)
                textColor: ThemeBackend.red
                filledTextColor: ThemeBackend.crust
                cornerRadius: ThemeBackend.borderRadius
                textFontSize: rootObj.s(12)
                iconFontSize: rootObj.s(15)
                fillDuration: 900
                onTriggered: shareRoot.run("Removing…", ["remove-look", shareRoot.look.file])
            }
            }
        }

        ScrollView {
            visible: shareRoot.look === null
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true

            ColumnLayout {
                id: listCol
                width: parent.width
                spacing: rootObj.s(10)

                Grid {
                    id: grid
                    readonly property real tile: (listCol.width - spacing * (columns - 1)) / columns
                    visible: shareRoot.looks.length > 0
                    columns: 3
                    spacing: rootObj.s(8)

                    Repeater {
                        model: shareRoot.looks
                        Rectangle {
                            id: tile
                            required property var modelData
                            width: grid.tile
                            height: width * 9 / 16 + rootObj.s(28)
                            radius: ThemeBackend.borderRadius
                            color: tileMouse.containsMouse ? ThemeBackend.surface1 : ThemeBackend.surface0
                            Behavior on color { ColorAnimation { duration: 150 } }

                            Image {
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.margins: rootObj.s(4)
                                height: width * 9 / 16
                                asynchronous: true
                                sourceSize.width: 480
                                fillMode: Image.PreserveAspectCrop
                                source: tile.modelData.preview ? "file://" + tile.modelData.preview : ""
                            }

                            Text {
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.margins: rootObj.s(6)
                                horizontalAlignment: Text.AlignHCenter
                                text: tile.modelData.name
                                elide: Text.ElideRight
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: rootObj.s(11)
                                color: ThemeBackend.text
                            }

                            MouseArea {
                                id: tileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: shareRoot.show(tile.modelData)
                            }
                        }
                    }
                }

                Label {
                    visible: shareRoot.looks.length === 0 || shareRoot.others > 0
                    text: (!shareRoot.loaded ? "Looking for looks…" : shareRoot.looks.length === 0 ? "No looks here yet. Paste a link below, or put a .bitelook file in your Downloads folder. " : "") + (shareRoot.others > 0 ? shareRoot.others + " more for caelestia, switch with Super+Esc to see them" : "")
                }

                Text {
                    text: "From the BITE-OS site"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: rootObj.s(13)
                    color: ThemeBackend.text
                    font.weight: Font.Bold
                }

                Label {
                    visible: shareRoot.online.length === 0
                    text: onlineProc.running ? "Looking on the site…" : shareRoot.onlineNote
                }

                Grid {
                    id: onlineGrid
                    readonly property real tile: (listCol.width - spacing * (columns - 1)) / columns
                    visible: shareRoot.online.length > 0
                    columns: 3
                    spacing: rootObj.s(8)

                    Repeater {
                        model: shareRoot.online
                        Rectangle {
                            id: onlineTile
                            required property var modelData
                            width: onlineGrid.tile
                            height: width * 9 / 16 + rootObj.s(28)
                            radius: ThemeBackend.borderRadius
                            color: onlineMouse.containsMouse ? ThemeBackend.surface1 : ThemeBackend.surface0
                            Behavior on color { ColorAnimation { duration: 150 } }

                            Image {
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.margins: rootObj.s(4)
                                height: width * 9 / 16
                                asynchronous: true
                                sourceSize.width: 480
                                fillMode: Image.PreserveAspectCrop
                                source: onlineTile.modelData.preview ? "file://" + onlineTile.modelData.preview : ""
                            }

                            Text {
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.margins: rootObj.s(6)
                                horizontalAlignment: Text.AlignHCenter
                                text: onlineTile.modelData.name + "  by " + onlineTile.modelData.author
                                elide: Text.ElideRight
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: rootObj.s(11)
                                color: ThemeBackend.text
                            }

                            MouseArea {
                                id: onlineMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: shareRoot.run("Getting " + onlineTile.modelData.name + "…", ["get", "bite-os://look/" + onlineTile.modelData.id])
                            }
                        }
                    }
                }

                Text {
                    text: "Download a look"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: rootObj.s(13)
                    color: ThemeBackend.text
                    font.weight: Font.Bold
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: rootObj.s(8)

                    Input {
                        Layout.fillWidth: true
                        Layout.preferredHeight: rootObj.s(36)
                        placeholderText: "paste a https:// link"
                        fontFamily: "Adwaita Mono"
                        fontPixelSize: rootObj.s(12)
                        text: shareRoot.link
                        onTextEdited: (t) => shareRoot.link = t
                    }

            FillButton {
                Layout.preferredWidth: rootObj.s(130)
                Layout.preferredHeight: rootObj.s(36)
                buttonText: "Download"
                buttonIcon: "󰇚"
                accentColor: ThemeBackend.blue
                baseColor: ThemeBackend.surface0
                hoverColor: Qt.alpha(ThemeBackend.blue, 0.15)
                textColor: ThemeBackend.blue
                filledTextColor: ThemeBackend.crust
                cornerRadius: ThemeBackend.borderRadius
                textFontSize: rootObj.s(12)
                iconFontSize: rootObj.s(15)
                fillDuration: 250
                onTriggered: if (shareRoot.link.trim() !== "") shareRoot.run("Downloading and checking it…", ["get", shareRoot.link.trim()])
            }
                }

                Label { text: "It's checked and cleaned first, and nothing changes until you put it on." }

                Text {
                    text: "Share yours"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: rootObj.s(13)
                    color: ThemeBackend.text
                    font.weight: Font.Bold
                }

                Label { text: "Makes one file with your whole look: wallpaper, colours, bar, launcher, widgets, lock screen, window style, terminal and effects. You pick what gets photographed, your open windows are never in it. Your clipboard, notes, location and keybinds are never in it." }

                Input {
                    Layout.fillWidth: true
                    Layout.preferredHeight: rootObj.s(36)
                    placeholderText: "name your look"
                    fontFamily: "Adwaita Mono"
                    fontPixelSize: rootObj.s(12)
                    text: shareRoot.lookName
                    onTextEdited: (t) => shareRoot.lookName = t
                }

                Label { text: "What should be in the pictures?" + (shareRoot.shots.indexOf("launcher") >= 0 ? " (the launcher shows which apps you have)" : "") }

                Flow {
                    Layout.fillWidth: true
                    spacing: rootObj.s(6)
                    Repeater {
                        model: ["desktop", "bar", "lock", "terminal", "launcher"]
                        Chip {
                            required property string modelData
                            on: shareRoot.shots.indexOf(modelData) >= 0
                            text: shareRoot.shotNames[modelData]
                            onClicked: shareRoot.shots = shareRoot.flip(shareRoot.shots, modelData)
                        }
                    }
                }

            FillButton {
                Layout.fillWidth: true
                Layout.preferredHeight: rootObj.s(36)
                buttonText: "Share my look"
                buttonIcon: "󰒖"
                accentColor: ThemeBackend.green
                baseColor: ThemeBackend.surface0
                hoverColor: Qt.alpha(ThemeBackend.green, 0.15)
                textColor: ThemeBackend.green
                filledTextColor: ThemeBackend.crust
                cornerRadius: ThemeBackend.borderRadius
                textFontSize: rootObj.s(12)
                iconFontSize: rootObj.s(15)
                fillDuration: 250
                onTriggered: shareRoot.run("Taking the pictures, don't touch anything for a few seconds…", ["share", "--pictures", shareRoot.shots.join(",") || "none", shareRoot.lookName.trim() || "my-look"])
            }
            }
        }
    }
}
