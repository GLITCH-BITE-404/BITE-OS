import QtQuick
import Quickshell
import qs.services

Item {
    id: root

    property bool running: true
    readonly property bool live: running && visible && !BiteStyle.calm
    readonly property color neon: "#39ff14"
    readonly property color alarm: "#ff2e4d"
    readonly property string mono: "JetBrainsMono Nerd Font"
    readonly property string user: Quickshell.env("USER") || "root"
    readonly property real unit: Math.max(0.6, Math.min(width / 1920, height / 1080))
    readonly property bool granted: step === 0 && target > 0

    property bool cursor: true
    property int step: 0
    property real progress: 0
    property int target: 0
    readonly property var targets: ["gibson", "ctos-relay", "blume-core", "umbrella-vpn", "skynet-edge"]
    readonly property string host: targets[target % targets.length]

    function rnd(n: int): int {
        return Math.floor(Math.random() * n);
    }

    function hex(n: int): string {
        let s = "";
        for (let i = 0; i < n; i++)
            s += "0123456789abcdef"[rnd(16)];
        return s;
    }

    function ip(): string {
        return "10." + rnd(255) + "." + rnd(255) + "." + rnd(255);
    }

    function nextLine(): string {
        const script = ["\n" + user + "@bite-os:~# breach --target " + host, "[*] resolving " + host + " ... " + ip(), "[*] scanning 65535 ports", "    22/tcp   open   ssh", "    443/tcp  open   https", "    " + (1024 + rnd(60000)) + "/tcp  open   unknown", "[+] service fingerprint " + hex(16), "[*] sending payload  0x" + hex(8), "[!] firewall noticed us, rerouting via " + ip(), "[+] tunnel up  " + ip() + " -> " + ip(), "[*] bruteforcing key  " + hex(24), "[*] bruteforcing key  " + hex(24), "[*] bruteforcing key  " + hex(24), "[+] key found  " + hex(32), "[*] dumping /etc/shadow", "    root:$6$" + hex(28), "    admin:$6$" + hex(28), "[*] cleaning logs ... done", "[+] ACCESS GRANTED  " + host];
        const l = script[step];
        progress = (step + 1) / script.length;
        if (step + 1 >= script.length) {
            step = 0;
            target++;
        } else {
            step++;
        }
        return l;
    }

    Image {
        anchors.fill: parent
        source: "file://" + Quickshell.shellPath("assets/hack.webp")
        fillMode: Image.PreserveAspectCrop
        asynchronous: true

        layer.enabled: wallGlitch.active
        layer.effect: wallGlitch.effect

        GlitchBurst {
            id: wallGlitch
        }
    }

    MatrixRain {
        anchors.fill: parent
        opacity: 0.35
        running: root.running
    }

    Timer {
        interval: 6000
        repeat: true
        running: root.live
        onTriggered: {
            interval = 4000 + root.rnd(6000);
            wallGlitch.burst(0.8, 0);
        }
    }

    Timer {
        interval: 530
        repeat: true
        running: root.live
        onTriggered: root.cursor = !root.cursor
    }

    HackPanel {
        id: term

        x: 120 * root.unit
        y: 60 * root.unit
        width: 560 * root.unit
        height: 520 * root.unit
        title: "root shell // " + root.host

        Text {
            id: log

            property var lines: []

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            text: lines.join("\n") + (root.cursor ? " █" : "")
            textFormat: Text.PlainText
            color: root.neon
            font.family: root.mono
            font.pixelSize: 13 * root.unit
        }

        Timer {
            interval: 220
            repeat: true
            running: root.live
            onTriggered: {
                log.lines = log.lines.concat(root.nextLine().split("\n")).slice(-32);
                interval = root.step === 0 ? 2500 : 90 + root.rnd(360);
            }
        }
    }

    HackPanel {
        x: term.x
        anchors.top: term.bottom
        anchors.topMargin: 20 * root.unit
        width: term.width
        height: 330 * root.unit
        title: "memory dump // pid " + (1300 + root.target)

        Text {
            id: dump

            property var rows: []

            function row(): string {
                const bytes = [];
                let ascii = "";
                for (let i = 0; i < 12; i++) {
                    const v = root.rnd(256);
                    bytes.push(("0" + v.toString(16)).slice(-2));
                    ascii += v > 32 && v < 127 ? String.fromCharCode(v) : ".";
                }
                return "0x" + root.hex(8) + "  " + bytes.join(" ") + "  " + ascii;
            }

            text: rows.join("\n")
            textFormat: Text.PlainText
            color: Qt.alpha(root.neon, 0.75)
            font.family: root.mono
            font.pixelSize: 12 * root.unit
        }

        Timer {
            interval: 260
            repeat: true
            running: root.live
            triggeredOnStart: true
            onTriggered: {
                const r = dump.rows.slice(-17);
                while (r.length < 18)
                    r.push(dump.row());
                dump.rows = r;
            }
        }
    }

    HackPanel {
        id: net

        anchors.right: parent.right
        anchors.rightMargin: 60 * root.unit
        y: term.y
        width: 470 * root.unit
        height: 330 * root.unit
        title: "network map"

        Repeater {
            model: 11

            Item {
                id: node

                required property int index
                readonly property real px: 20 + (index * 37 % 100) / 100 * (net.width - 110)
                readonly property real py: 14 + (index * 61 % 100) / 100 * (net.height - 80)
                readonly property real cx: net.width / 2 - 14
                readonly property real cy: net.height / 2 - 24
                readonly property color tone: index < root.progress * 11 ? root.neon : root.alarm

                Rectangle {
                    x: node.cx
                    y: node.cy
                    width: Math.hypot(node.px - node.cx, node.py - node.cy)
                    height: 1
                    color: Qt.alpha(node.tone, 0.5)
                    transformOrigin: Item.TopLeft
                    rotation: Math.atan2(node.py - node.cy, node.px - node.cx) * 180 / Math.PI
                }

                Rectangle {
                    x: node.px - 5
                    y: node.py - 5
                    width: 10
                    height: 10
                    radius: 5
                    color: node.tone
                }

                Text {
                    x: node.px + 9
                    y: node.py - 7
                    text: "node-" + (node.index + 1)
                    color: Qt.alpha(node.tone, 0.8)
                    font.family: root.mono
                    font.pixelSize: 10 * root.unit
                }
            }
        }

        Rectangle {
            x: net.width / 2 - 22
            y: net.height / 2 - 32
            width: 16
            height: 16
            color: "#eaffea"
        }
    }

    HackPanel {
        id: stats

        anchors.right: net.right
        anchors.top: net.bottom
        anchors.topMargin: 20 * root.unit
        width: net.width
        height: 190 * root.unit
        title: "operation status"

        Column {
            anchors.fill: parent
            spacing: 11 * root.unit

            Repeater {
                model: ["firewall", "encryption", "root access"]

                Row {
                    id: stat

                    required property string modelData
                    required property int index
                    readonly property int filled: Math.round(20 * Math.max(0, Math.min(1, root.progress * 3 - index)))

                    spacing: 10

                    Text {
                        width: 110 * root.unit
                        text: stat.modelData
                        color: root.neon
                        font.family: root.mono
                        font.pixelSize: 13 * root.unit
                    }

                    Text {
                        text: "█".repeat(stat.filled) + "░".repeat(20 - stat.filled) + "  " + (stat.filled * 5) + "%"
                        color: stat.filled === 20 ? root.neon : "#ffcc00"
                        font.family: root.mono
                        font.pixelSize: 13 * root.unit
                    }
                }
            }

            Text {
                text: root.granted ? "> ACCESS GRANTED" : "> breach in progress" + (root.cursor ? "_" : "")
                textFormat: Text.PlainText
                color: root.granted ? "#eaffea" : root.alarm
                font.family: root.mono
                font.pixelSize: 16 * root.unit
                font.bold: true
            }
        }
    }

    HackPanel {
        anchors.right: net.right
        anchors.top: stats.bottom
        anchors.topMargin: 20 * root.unit
        width: net.width
        height: 310 * root.unit
        title: "packet sniffer"

        Text {
            id: packets

            property var rows: []

            text: rows.join("\n")
            textFormat: Text.PlainText
            color: Qt.alpha(root.neon, 0.75)
            font.family: root.mono
            font.pixelSize: 12 * root.unit
        }

        Timer {
            interval: 340
            repeat: true
            running: root.live
            triggeredOnStart: true
            onTriggered: {
                const r = packets.rows.slice(-15);
                while (r.length < 16)
                    r.push(Qt.formatTime(new Date(), "hh:mm:ss") + "  " + ["TCP", "UDP", "TLS", "SSH"][root.rnd(4)] + "  " + root.ip() + " > " + root.ip() + "  " + (40 + root.rnd(1400)));
                packets.rows = r;
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 60 * root.unit
        text: Time.format("hh:mm") + "  //  " + root.user + "@bite-os"
        color: root.neon
        font.family: root.mono
        font.pixelSize: 16 * root.unit
        font.letterSpacing: 2
    }
}
