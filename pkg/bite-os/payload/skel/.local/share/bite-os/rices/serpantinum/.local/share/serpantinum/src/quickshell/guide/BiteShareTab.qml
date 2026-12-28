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
    opacity: visible ? 1.0 : 0.0
    property real slideY: visible ? 0 : rootObj.s(10)

    Behavior on slideY { NumberAnimation { duration: 250; easing.type: Easing.OutQuart } }
    transform: Translate { y: slideY }
    Behavior on opacity { NumberAnimation { duration: 250 } }

    property string lookName: ""
    property string statusLine: ""
    property bool canUndo: false
    property bool busy: false
    property string openFile: ""
    property var picked: []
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
    ListModel { id: looks }

    function shq(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    function refresh() { listProc.running = true; }
    onVisibleChanged: if (visible) refresh()
    Component.onCompleted: refresh()

    function detached(cmd) {
        if (shareRoot.busy) return;
        shareRoot.busy = true;
        shareRoot.statusLine = "Working… the shell restarts in a moment";
        unlock.restart();
        Quickshell.execDetached(["setsid", "-f", "bash", "-c",
            "out=$(" + cmd + " 2>&1) || notify-send -a BITE-OS 'That did not work' \"$(tail -n 1 <<< \"$out\")\""]);
    }

    Timer {
        id: unlock
        interval: 20000
        onTriggered: { shareRoot.busy = false; shareRoot.statusLine = ""; shareRoot.refresh(); }
    }

    Process {
        id: listProc
        running: false
        command: ["/usr/bin/rice", "looks"]
        stdout: StdioCollector {
            onStreamFinished: {
                looks.clear();
                for (const l of (this.text || "").trim().split("\n")) {
                    let p = l.split("\t");
                    if (p[0] === "UNDO") shareRoot.canUndo = p[1] === "1";
                    else if (p.length >= 4) looks.append({ file: p[0], lname: p[1], desktop: p[2], parts: p[3], preview: p[4] || "", partKeys: p[5] || "" });
                }
            }
        }
    }

    Process {
        id: shareProc
        running: false
        onExited: (code) => {
            shareRoot.busy = false;
            shareRoot.statusLine = code === 0 ? "Done, it's in your Downloads folder. Check the picture below before you send it" : "That didn't work, try again";
            shareRoot.refresh();
        }
    }

    Process {
        id: removeProc
        running: false
        onExited: (code) => {
            shareRoot.statusLine = code === 0 ? "Moved to the trash" : "Couldn't remove it";
            shareRoot.refresh();
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: rootObj.s(14)

        Text {
            text: "Share"
            font.family: ThemeBackend.fontFamily
            font.pixelSize: rootObj.s(22)
            color: ThemeBackend.text
            font.weight: Font.Bold
        }

        Text {
            text: "Makes one file with your whole look: wallpaper, colours, bar, launcher, widgets, lock screen, window style, terminal and effects. The picture shows your empty desktop, never your windows. Your clipboard, notes, location and keybinds are never in it."
            font.family: ThemeBackend.fontFamily
            font.pixelSize: rootObj.s(11)
            color: ThemeBackend.subtext0
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Text {
            text: shareRoot.statusLine
            font.family: ThemeBackend.fontFamily
            font.pixelSize: rootObj.s(11)
            color: ThemeBackend.peach
            visible: shareRoot.statusLine !== ""
        }

        Input {
            Layout.fillWidth: true
            Layout.preferredHeight: rootObj.s(36)
            placeholderText: "name your look"
            fontFamily: "Adwaita Mono"
            fontPixelSize: rootObj.s(12)
            text: shareRoot.lookName
            onTextEdited: (t) => shareRoot.lookName = t
        }

        FillButton {
            Layout.fillWidth: true
            Layout.preferredHeight: rootObj.s(38)
            buttonText: "Share my look"
            buttonIcon: "󰒖"
            accentColor: ThemeBackend.green
            baseColor: ThemeBackend.surface0
            hoverColor: Qt.alpha(ThemeBackend.green, 0.15)
            textColor: ThemeBackend.green
            filledTextColor: ThemeBackend.crust
            cornerRadius: ThemeBackend.borderRadius
            textFontSize: rootObj.s(12)
            iconFontSize: rootObj.s(16)
            fillDuration: 900
            onTriggered: {
                if (shareRoot.busy) return;
                shareRoot.busy = true;
                shareRoot.statusLine = "Making the file…";
                shareProc.command = ["setsid", "-w", "/usr/bin/rice", "share", shareRoot.lookName.trim() || "my-look"];
                shareProc.running = true;
            }
        }

        FillButton {
            visible: shareRoot.canUndo
            Layout.fillWidth: true
            Layout.preferredHeight: rootObj.s(38)
            buttonText: "Undo the look I tried"
            buttonIcon: "󰕌"
            accentColor: ThemeBackend.peach
            baseColor: ThemeBackend.surface0
            hoverColor: Qt.alpha(ThemeBackend.peach, 0.15)
            textColor: ThemeBackend.peach
            filledTextColor: ThemeBackend.crust
            cornerRadius: ThemeBackend.borderRadius
            textFontSize: rootObj.s(12)
            iconFontSize: rootObj.s(16)
            fillDuration: 900
            onTriggered: shareRoot.detached("/usr/bin/rice undo-look")
        }

        Text {
            text: "Try a look"
            font.family: ThemeBackend.fontFamily
            font.pixelSize: rootObj.s(13)
            color: ThemeBackend.text
            font.weight: Font.Bold
            Layout.topMargin: rootObj.s(8)
        }

        Text {
            text: "Put a .bitelook file in your Downloads folder and it shows up here"
            font.family: ThemeBackend.fontFamily
            font.pixelSize: rootObj.s(11)
            color: ThemeBackend.subtext0
            visible: looks.count === 0
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true

            ColumnLayout {
                width: parent.width
                spacing: rootObj.s(14)

                Repeater {
                    model: looks
                    ColumnLayout {
                        id: lookCard
                        readonly property bool open: shareRoot.openFile === model.file
                        readonly property var keys: model.partKeys.split(",").filter(k => shareRoot.partNames[k])
                        Layout.fillWidth: true
                        spacing: rootObj.s(8)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: rootObj.s(8)

                            Rectangle {
                                visible: model.preview !== ""
                                Layout.preferredWidth: rootObj.s(224)
                                Layout.preferredHeight: rootObj.s(126)
                                color: ThemeBackend.surface0
                                clip: true
                                Image {
                                    anchors.fill: parent
                                    asynchronous: true
                                    fillMode: Image.PreserveAspectCrop
                                    source: model.preview ? "file://" + model.preview : ""
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    text: model.lname
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: rootObj.s(12)
                                    color: ThemeBackend.text
                                }
                                Text {
                                    text: model.desktop + ": " + model.parts
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: rootObj.s(10)
                                    color: ThemeBackend.subtext0
                                }
                            }

                            FillButton {
                                Layout.preferredWidth: rootObj.s(104)
                                Layout.preferredHeight: rootObj.s(30)
                                buttonText: "Remove"
                                buttonIcon: "󰆴"
                                accentColor: ThemeBackend.red
                                baseColor: ThemeBackend.surface0
                                hoverColor: Qt.alpha(ThemeBackend.red, 0.15)
                                textColor: ThemeBackend.red
                                filledTextColor: ThemeBackend.crust
                                cornerRadius: ThemeBackend.borderRadius
                                textFontSize: rootObj.s(11)
                                iconFontSize: rootObj.s(13)
                                fillDuration: 900
                                onTriggered: {
                                    removeProc.command = ["/usr/bin/rice", "remove-look", model.file];
                                    removeProc.running = true;
                                }
                            }

                            FillButton {
                                Layout.preferredWidth: rootObj.s(104)
                                Layout.preferredHeight: rootObj.s(30)
                                buttonText: lookCard.open ? "Put it on" : "Try it"
                                buttonIcon: "󰏘"
                                accentColor: ThemeBackend.mauve
                                baseColor: ThemeBackend.surface0
                                hoverColor: Qt.alpha(ThemeBackend.mauve, 0.15)
                                textColor: ThemeBackend.mauve
                                filledTextColor: ThemeBackend.crust
                                cornerRadius: ThemeBackend.borderRadius
                                textFontSize: rootObj.s(11)
                                iconFontSize: rootObj.s(13)
                                fillDuration: 900
                                onTriggered: {
                                    if (shareRoot.busy) return;
                                    if (!lookCard.open) {
                                        shareRoot.picked = lookCard.keys.slice();
                                        shareRoot.openFile = model.file;
                                        return;
                                    }
                                    if (shareRoot.picked.length === 0) {
                                        shareRoot.statusLine = "Pick at least one thing to change";
                                        return;
                                    }
                                    shareRoot.openFile = "";
                                    shareRoot.detached("/usr/bin/rice try --yes --only " + shareRoot.shq(shareRoot.picked.join(",")) + " " + shareRoot.shq(model.file));
                                }
                            }
                        }

                        Text {
                            visible: lookCard.open
                            text: "Click what you want to keep from your own look"
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: rootObj.s(10)
                            color: ThemeBackend.subtext0
                        }

                        Flow {
                            visible: lookCard.open
                            Layout.fillWidth: true
                            spacing: rootObj.s(6)

                            Repeater {
                                model: lookCard.open ? lookCard.keys : []
                                Rectangle {
                                    id: chip
                                    required property string modelData
                                    readonly property bool on: shareRoot.picked.indexOf(modelData) >= 0
                                    signal clicked
                                    property string text: shareRoot.partNames[modelData]
                                    width: chipText.implicitWidth + rootObj.s(24)
                                    height: rootObj.s(30)
                                    radius: ThemeBackend.borderRadius
                                    color: on ? ThemeBackend.mauve : ThemeBackend.surface0
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                    onClicked: shareRoot.picked = on ? shareRoot.picked.filter(k => k !== modelData) : shareRoot.picked.concat([modelData])

                                    Text {
                                        id: chipText
                                        anchors.centerIn: parent
                                        text: (chip.on ? "󰄬 " : "") + chip.text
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
                            }
                        }
                    }
                }
            }
        }
    }
}
