import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../"
import "../reusables"

Item {
    id: autoRoot
    required property var rootObj
    required property int tabIndex
    property int subTabIndex: 1

    anchors.fill: parent
    visible: rootObj.currentTab === tabIndex && rootObj.currentSubTab === subTabIndex
    opacity: visible ? 1.0 : 0.0
    property real slideY: visible ? 0 : rootObj.s(10)

    Behavior on slideY { NumberAnimation { duration: 250; easing.type: Easing.OutQuart } }
    transform: Translate { y: slideY }
    Behavior on opacity { NumberAnimation { duration: 250 } }

    property string statusLine: ""
    property bool busy: false
    property string confirmDir: ""

    ListModel { id: autoSaves }

    function when(s) {
        let b = (s || "").split("-");
        return (b.length === 2 && b[0].length === 8 && b[1].length >= 4)
            ? (b[0].slice(4, 6) + "/" + b[0].slice(6, 8) + " " + b[1].slice(0, 2) + ":" + b[1].slice(2, 4))
            : "";
    }

    function why(kind, w) {
        if (kind === "LAST") return "how you left it last time";
        if (kind === "CRASHED") return "failed to start — set aside by the watchdog";
        if (w.indexOf("before-load-") === 0) return "before switching to " + w.slice(12);
        if (w === "before-rollback") return "before a rollback";
        return w;
    }

    function shq(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }

    Process {
        id: listProc
        running: false
        command: ["bash", "-c", "~/.config/glitch/bin/rice autolist"]
        stdout: StdioCollector {
            onStreamFinished: {
                autoSaves.clear();
                let lines = (this.text || "").trim().split("\n");
                for (let i = 0; i < lines.length; i++) {
                    if (!lines[i]) continue;
                    let p = lines[i].split("\t");
                    autoSaves.append({
                        kind: p[0] || "",
                        dir: p[1] || "",
                        rice: p[2] || "",
                        swhen: autoRoot.when(p[3]),
                        sdesc: autoRoot.why(p[0] || "", p[4] || "")
                    });
                }
            }
        }
    }

    function refresh() { autoRoot.confirmDir = ""; listProc.running = true; }
    onVisibleChanged: if (visible) refresh()
    Component.onCompleted: refresh()

    Process {
        id: actionProc
        running: false
        property string label: ""
        stdout: StdioCollector {
            onStreamFinished: {
                autoRoot.busy = false;
                autoRoot.statusLine = this.text.trim().endsWith("BITE_OK") ? actionProc.label : "That didn't work, nothing was changed";
                autoRoot.refresh();
            }
        }
    }

    function runAction(label, cmd) {
        if (autoRoot.busy) return;
        autoRoot.busy = true;
        autoRoot.statusLine = label + " …";
        actionProc.label = label;
        actionProc.command = ["bash", "-c", "{ " + cmd + "\n} 2>&1 && echo BITE_OK"];
        actionProc.running = true;
    }

    function loadCopy(dir, rice) {
        autoRoot.statusLine = "Loading " + rice + " …";
        Quickshell.execDetached(["setsid", "-f", "bash", "-c",
            "DOTS_SRC=" + shq(dir) + " ~/.config/glitch/bin/dots-switch.sh " + shq(rice)]);
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: rootObj.s(14)

        BiteSearch { title: "Auto saves"; description: "Copies made for you every time you switch"; searchKeywords: "bite bite-os backup restore rice copy" }
        Text {
            text: "Auto saves"
            font.family: ThemeBackend.fontFamily
            font.weight: Font.Bold
            font.pixelSize: rootObj.s(22)
            color: ThemeBackend.text
        }

        Text {
            text: "Copies made for you: how each desktop was when you last left it, and one before every switch. "
                + "Load puts it on your screen. Keep makes it your last save."
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            font.family: ThemeBackend.fontFamily
            font.pixelSize: rootObj.s(11)
            color: ThemeBackend.subtext0
        }

        Text {
            visible: autoRoot.statusLine !== ""
            text: autoRoot.statusLine
            font.family: ThemeBackend.fontFamily
            font.pixelSize: rootObj.s(11)
            color: ThemeBackend.peach
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true

            ColumnLayout {
                width: parent.width
                spacing: rootObj.s(14)

                Text {
                    visible: autoSaves.count === 0
                    text: "no auto saves yet — they appear the first time you switch rice"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: rootObj.s(11)
                    color: ThemeBackend.subtext0
                }

                Repeater {
                    model: autoSaves
                    RowLayout {
                        id: row
                        Layout.fillWidth: true
                        spacing: rootObj.s(8)
                        readonly property bool known: model.rice !== ""
                        readonly property bool confirming: autoRoot.confirmDir === model.dir
                        readonly property color kindColor: model.kind === "LAST" ? ThemeBackend.green
                            : model.kind === "CRASHED" ? ThemeBackend.red : ThemeBackend.subtext1

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: rootObj.s(6)
                                Text {
                                    text: row.known ? model.rice : "unknown rice"
                                    elide: Text.ElideRight
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: rootObj.s(12)
                                    font.bold: model.kind !== "AUTO"
                                    color: ThemeBackend.text
                                }
                                Rectangle {
                                    implicitWidth: kindBadge.implicitWidth + rootObj.s(12)
                                    implicitHeight: kindBadge.implicitHeight + rootObj.s(4)
                                    radius: height / 2
                                    color: Qt.alpha(row.kindColor, 0.18)
                                    Text {
                                        id: kindBadge
                                        anchors.centerIn: parent
                                        text: model.kind === "LAST" ? "last used"
                                            : model.kind === "CRASHED" ? "crashed" : "auto"
                                        font.family: ThemeBackend.fontFamily
                                        font.pixelSize: rootObj.s(9)
                                        font.bold: true
                                        color: row.kindColor
                                    }
                                }
                                Item { Layout.fillWidth: true }
                            }
                            Text {
                                text: model.swhen + "   " + model.sdesc
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: rootObj.s(10)
                                color: ThemeBackend.subtext0
                            }
                        }

                        ClickButton {
                            visible: row.known
                            Layout.preferredWidth: rootObj.s(80)
                            Layout.preferredHeight: rootObj.s(30)
                            buttonText: "Load"
                            buttonIcon: "󰁯"
                            textFontSize: rootObj.s(11)
                            iconFontSize: rootObj.s(13)
                            cornerRadius: ThemeBackend.borderRadius
                            accentColor: ThemeBackend.surface0
                            textColor: ThemeBackend.peach
                            onTriggered: autoRoot.loadCopy(model.dir, model.rice)
                        }

                        ClickButton {
                            visible: row.known
                            Layout.preferredWidth: rootObj.s(row.confirming ? 104 : 96)
                            Layout.preferredHeight: rootObj.s(30)
                            buttonText: row.confirming ? "Replace?" : "Keep"
                            buttonIcon: "󰆓"
                            textFontSize: rootObj.s(11)
                            iconFontSize: rootObj.s(13)
                            cornerRadius: ThemeBackend.borderRadius
                            accentColor: row.confirming ? Qt.alpha(ThemeBackend.green, 0.25) : ThemeBackend.surface0
                            textColor: ThemeBackend.green
                            onTriggered: {
                                if (!row.confirming) { autoRoot.confirmDir = model.dir; return; }
                                autoRoot.confirmDir = "";
                                autoRoot.runAction("Saved as your " + model.rice,
                                    "~/.config/glitch/bin/rice promote " + autoRoot.shq(model.dir) + " " + autoRoot.shq(model.rice)
                                    + " -m " + autoRoot.shq("from auto save " + model.swhen));
                            }
                        }
                    }
                }
            }
        }
    }
}
