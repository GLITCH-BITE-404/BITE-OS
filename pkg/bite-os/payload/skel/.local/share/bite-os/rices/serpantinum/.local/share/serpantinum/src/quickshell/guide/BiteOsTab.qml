import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../"
import "../reusables"

Item {
    id: biteTabRoot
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

    property string activeRice: "…"
    property string activeShell: "…"
    property string statusLine: ""
    property bool busy: false

    property string saveLabel: ""
    property int historyLimit: 10
    ListModel { id: riceHistory }

    Process {
        id: riceLogProc
        running: false
        command: ["bash", "-c",
            "V=\"$HOME/.local/share/bite-os/rices\"; A=$(cat \"$V/.active\" 2>/dev/null); " +
            "m() { sed -n \"s/^$1=//p\" \"$2\" 2>/dev/null | head -n 1; }; " +
            "[ -n \"$A\" ] && [ -f \"$V/$A/meta.txt\" ] && " +
            "printf 'CUR\\t%s\\t%s\\t%s\\n' \"$A\" \"$(m saved \"$V/$A/meta.txt\")\" \"$(m label \"$V/$A/meta.txt\")\"; " +
            "for d in \"$V\"/_replaced/*/; do [ -d \"$d\" ] || continue; id=$(basename \"$d\"); " +
            "s=$(m saved \"$d/meta.txt\"); [ -n \"$s\" ] || s=${id: -15}; " +
            "printf 'OLD\\t%s\\t%s\\t%s\\n' \"$id\" \"$s\" \"$(m label \"$d/meta.txt\")\"; " +
            "done | sort -t$'\\t' -k3,3r; " +
            "echo \"LIMIT=$(. ${XDG_CONFIG_HOME:-$HOME/.config}/bite-os/rice.conf 2>/dev/null; echo ${HISTORY_LIMIT:-10})\""]
        stdout: StdioCollector {
            onStreamFinished: {
                riceHistory.clear();
                function when(s) {
                    let b = (s || "").split("-");
                    return (b.length === 2 && b[0].length === 8 && b[1].length >= 4)
                        ? (b[0].slice(4, 6) + "/" + b[0].slice(6, 8) + " " + b[1].slice(0, 2) + ":" + b[1].slice(2, 4))
                        : "";
                }
                let lines = (this.text || "").trim().split("\n");
                for (let i = 0; i < lines.length; i++) {
                    if (!lines[i]) continue;
                    if (lines[i].indexOf("LIMIT=") === 0) {
                        biteTabRoot.historyLimit = parseInt(lines[i].slice(6)) || 10;
                        continue;
                    }
                    let p = lines[i].split("\t");
                    if (p[0] === "CUR") {
                        riceHistory.append({ sid: "", iscur: true,
                            slabel: p[3] || "current save", swhen: when(p[2]) });
                    } else if (p[0] === "OLD") {
                        riceHistory.append({ sid: p[1] || "", iscur: false,
                            slabel: p[3] || "unnamed save", swhen: when(p[2]) });
                    }
                }
            }
        }
    }

    function refresh() { riceStatusProc.running = true; riceLogProc.running = true; }

    onVisibleChanged: if (visible) refresh()
    Component.onCompleted: refresh()

    Process {
        id: riceStatusProc
        running: false
        command: ["bash", "-c",
            "printf '%s\\n%s\\n' \"$(cat ~/.local/share/bite-os/rices/.active 2>/dev/null || echo unknown)\" \"$(cat ~/.local/state/bite-os/active-shell 2>/dev/null || echo unknown)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                let out = this.text;
                if (!out) return;
                let parts = out.trim().split("\n");
                biteTabRoot.activeRice = (parts[0] || "unknown").trim();
                biteTabRoot.activeShell = (parts[1] || "unknown").trim();
            }
        }
    }

    Process {
        id: actionProc
        running: false
        property string label: ""
        stdout: StdioCollector {
            onStreamFinished: {
                biteTabRoot.busy = false;
                biteTabRoot.statusLine = this.text.trim().endsWith("BITE_OK") ? actionProc.label : "That didn't work, nothing was changed";
                biteTabRoot.refresh();
            }
        }
    }

    function loadSave(from) {
        biteTabRoot.statusLine = "Loading… the shell restarts in a moment";
        Quickshell.execDetached(["setsid", "-f", "bash", "-c",
            from + " ~/.config/glitch/bin/dots-switch.sh \"$(cat ~/.local/share/bite-os/rices/.active)\" >/dev/null 2>&1"]);
    }

    function runAction(label, cmd) {
        if (biteTabRoot.busy) return;
        biteTabRoot.busy = true;
        biteTabRoot.statusLine = label + " …";
        actionProc.label = label;
        actionProc.command = ["bash", "-c", "{ " + cmd + "\n} 2>&1 && echo BITE_OK"];
        actionProc.running = true;
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: rootObj.s(14)

        BiteSearch { title: "Save my desktop"; description: "Keep how your desktop is now"; searchKeywords: "bite bite-os save rice vault backup" }
        BiteSearch { title: "Go back to my last save"; description: "Undo what you changed since then"; searchKeywords: "bite bite-os restore undo revert rice" }
        BiteSearch { title: "Switch desktop"; description: "Swap between caelestia and serpantinum"; searchKeywords: "bite bite-os rice dots change caelestia serpantinum" }
        Text {
            text: "BITE-OS"
            font.family: ThemeBackend.fontFamily
            font.weight: Font.Bold
            font.pixelSize: rootObj.s(22)
            color: ThemeBackend.text
        }

        Text {
            text: "GLITCH-BITE-404  ·  github.com/GLITCH-BITE-404/BITE-OS"
            font.family: ThemeBackend.fontFamily
            font.pixelSize: rootObj.s(11)
            color: ThemeBackend.subtext0
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: infoCol.implicitHeight + rootObj.s(16)
            radius: ThemeBackend.clampedBorderRadius
            color: Qt.alpha(ThemeBackend.surface0, 0.55)

            ColumnLayout {
                id: infoCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: rootObj.s(12)
                spacing: rootObj.s(4)

                Text {
                    text: "active rice:  " + biteTabRoot.activeRice
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: rootObj.s(12)
                    color: ThemeBackend.green
                }
                Text {
                    text: "active shell: " + biteTabRoot.activeShell
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: rootObj.s(12)
                    color: ThemeBackend.subtext1
                }
                Text {
                    visible: biteTabRoot.statusLine !== ""
                    text: biteTabRoot.statusLine
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: rootObj.s(11)
                    color: ThemeBackend.peach
                }
            }
        }

        Text {
            text: "A save is a copy of your desktop's settings: keybinds, bar, theme, widgets and lock screen. It does not include your personal files, your apps, or which wallpaper is set."
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            font.family: ThemeBackend.fontFamily
            font.pixelSize: rootObj.s(11)
            color: ThemeBackend.subtext0
        }

        Input {
            Layout.fillWidth: true
            Layout.preferredHeight: rootObj.s(36)
            placeholderText: "name this save (optional)"
            fontFamily: "Adwaita Mono"
            fontPixelSize: rootObj.s(12)
            text: biteTabRoot.saveLabel
            onTextEdited: (t) => biteTabRoot.saveLabel = t
        }

        FillButton {
            Layout.fillWidth: true
            Layout.preferredHeight: rootObj.s(38)
            buttonText: "Save my desktop"
            buttonIcon: "󰆓"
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
                let lbl = biteTabRoot.saveLabel.replace(/'/g, "'\\''");
                let m = lbl.trim() !== "" ? (" -m '" + lbl + "'") : "";
                biteTabRoot.runAction("Saved",
                    "~/.config/glitch/bin/rice save \"$(cat ~/.local/share/bite-os/rices/.active)\"" + m + " --force");
                biteTabRoot.saveLabel = "";
            }
        }

        FillButton {
            Layout.fillWidth: true
            Layout.preferredHeight: rootObj.s(38)
            buttonText: "Go back to my last save"
            buttonIcon: "󰕌"
            accentColor: ThemeBackend.peach
            baseColor: ThemeBackend.surface0
            hoverColor: Qt.alpha(ThemeBackend.peach, 0.15)
            textColor: ThemeBackend.peach
            filledTextColor: ThemeBackend.crust
            cornerRadius: ThemeBackend.borderRadius
            textFontSize: rootObj.s(12)
            iconFontSize: rootObj.s(16)
            fillDuration: 1400
            onTriggered: biteTabRoot.loadSave("DOTS_FROM_VAULT=1")
        }

        Text {
            text: "My saves"
            font.family: ThemeBackend.fontFamily
            font.weight: Font.Bold
            font.pixelSize: rootObj.s(13)
            color: ThemeBackend.text
            Layout.topMargin: rootObj.s(8)
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: rootObj.s(80)
            contentWidth: availableWidth
            clip: true

            ColumnLayout {
                width: parent.width
                spacing: rootObj.s(14)

                Text {
                    visible: riceHistory.count === 0
                    text: "no earlier saves yet — they appear each time you save over a rice"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: rootObj.s(11)
                    color: ThemeBackend.subtext0
                }

                Repeater {
                    model: riceHistory
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: rootObj.s(8)

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: rootObj.s(6)
                                Text {
                                    text: model.slabel
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: rootObj.s(12)
                                    font.bold: model.iscur
                                    color: ThemeBackend.text
                                }
                                Rectangle {
                                    visible: model.iscur
                                    implicitWidth: curBadge.implicitWidth + rootObj.s(12)
                                    implicitHeight: curBadge.implicitHeight + rootObj.s(4)
                                    radius: height / 2
                                    color: Qt.alpha(ThemeBackend.green, 0.18)
                                    Text {
                                        id: curBadge
                                        anchors.centerIn: parent
                                        text: "current"
                                        font.family: ThemeBackend.fontFamily
                                        font.pixelSize: rootObj.s(9)
                                        font.bold: true
                                        color: ThemeBackend.green
                                    }
                                }
                            }
                            Text {
                                text: model.iscur ? (model.swhen + "   your last save") : (model.swhen + "   " + model.sid)
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: rootObj.s(10)
                                color: ThemeBackend.subtext0
                            }
                        }

                        ClickButton {
                            visible: !model.iscur
                            Layout.preferredWidth: rootObj.s(92)
                            Layout.preferredHeight: rootObj.s(30)
                            buttonText: "Load"
                            buttonIcon: "󰕌"
                            textFontSize: rootObj.s(11)
                            iconFontSize: rootObj.s(13)
                            cornerRadius: ThemeBackend.borderRadius
                            accentColor: ThemeBackend.surface0
                            textColor: ThemeBackend.peach
                            onTriggered: biteTabRoot.loadSave("DOTS_SRC=\"$HOME/.local/share/bite-os/rices/_replaced/" + model.sid + "\"")
                        }

                        ClickButton {
                            Layout.preferredWidth: rootObj.s(34)
                            Layout.preferredHeight: rootObj.s(30)
                            buttonText: ""
                            buttonIcon: "󰩹"
                            iconFontSize: rootObj.s(14)
                            cornerRadius: ThemeBackend.borderRadius
                            accentColor: ThemeBackend.surface0
                            textColor: ThemeBackend.red
                            visible: !model.iscur
                            onTriggered: biteTabRoot.runAction("Deleted " + model.sid,
                                "~/.config/glitch/bin/rice delete '" + model.sid + "' -y")
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: rootObj.s(4)
            spacing: rootObj.s(10)

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    text: "Keep this many old saves"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: rootObj.s(12)
                    color: ThemeBackend.text
                }
                Text {
                    text: "older ones are removed automatically on save and swap"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: rootObj.s(10)
                    color: ThemeBackend.subtext0
                }
            }

            NumberSelector {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: rootObj.s(110)
                implicitHeight: rootObj.s(32)
                from: 1
                to: 100
                stepSize: 1
                decimals: 0
                value: biteTabRoot.historyLimit
                baseColor: ThemeBackend.surface0
                accentColor: ThemeBackend.mauve
                buttonColor: ThemeBackend.surface1
                buttonTextColor: ThemeBackend.text
                textColor: ThemeBackend.text
                borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
                cornerRadius: ThemeBackend.borderRadius
                fontFamily: ThemeBackend.fontFamily
                fontPixelSize: rootObj.s(11)
                onValueChanged: function(val) {
                    let num = (typeof val === "number" && !isNaN(val)) ? val : value;
                    let n = Math.round(num);
                    if (!isFinite(n) || n < 1 || n > 100) return;
                    if (n === biteTabRoot.historyLimit) return;
                    biteTabRoot.historyLimit = n;
                    biteTabRoot.runAction("History limit " + n,
                        "~/.config/glitch/bin/rice limit " + n);
                }
            }
        }

        Text {
            text: "Switch desktop"
            font.family: ThemeBackend.fontFamily
            font.weight: Font.Bold
            font.pixelSize: rootObj.s(13)
            color: ThemeBackend.text
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: rootObj.s(8)

            FillButton {
                Layout.fillWidth: true
                Layout.preferredHeight: rootObj.s(36)
                buttonText: "caelestia"
                buttonIcon: "󰋜"
                accentColor: ThemeBackend.blue
                baseColor: ThemeBackend.surface0
                hoverColor: Qt.alpha(ThemeBackend.blue, 0.15)
                textColor: ThemeBackend.blue
                filledTextColor: ThemeBackend.crust
                cornerRadius: ThemeBackend.borderRadius
                textFontSize: rootObj.s(11)
                iconFontSize: rootObj.s(14)
                fillDuration: 1400
                onTriggered: biteTabRoot.runAction("Swapping to caelestia",
                    "~/.config/glitch/bin/dots-switch.sh caelestia")
            }

            FillButton {
                Layout.fillWidth: true
                Layout.preferredHeight: rootObj.s(36)
                buttonText: "serpantinum"
                buttonIcon: "󰋜"
                accentColor: ThemeBackend.mauve
                baseColor: ThemeBackend.surface0
                hoverColor: Qt.alpha(ThemeBackend.mauve, 0.15)
                textColor: ThemeBackend.mauve
                filledTextColor: ThemeBackend.crust
                cornerRadius: ThemeBackend.borderRadius
                textFontSize: rootObj.s(11)
                iconFontSize: rootObj.s(14)
                fillDuration: 1400
                onTriggered: biteTabRoot.runAction("Swapping to serpantinum",
                    "~/.config/glitch/bin/dots-switch.sh serpantinum")
            }
        }
    }
}
