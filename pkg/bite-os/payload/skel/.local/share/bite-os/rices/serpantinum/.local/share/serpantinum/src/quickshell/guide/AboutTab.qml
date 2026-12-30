import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../"
import "../reusables"

GuideTab {
    id: aboutTabRoot

    property string biteLocal: ""
    property string biteRemote: ""
    property bool   biteUpdate: false
    property bool   biteChecked: false

    Process {
        id: biteUpdateProc
        running: false
        command: ["bash", "-c",
            "cat \"${XDG_STATE_HOME:-$HOME/.local/state}/bite-os/update.json\" 2>/dev/null || echo '{}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let u = JSON.parse(this.text || "{}");
                    aboutTabRoot.biteLocal   = u.local  || "";
                    aboutTabRoot.biteRemote  = u.remote || "";
                    aboutTabRoot.biteUpdate  = u.available === true;
                    aboutTabRoot.biteChecked = (u.checked || 0) > 0;
                } catch (e) { aboutTabRoot.biteChecked = false; }
            }
        }
    }

    readonly property bool showUpdatePanel: true

    property real updateTransitionProgress: 1.0
    Behavior on updateTransitionProgress {
        NumberAnimation {
            duration: 400
            easing.type: Easing.OutQuint
        }
    }

    function activateTab() {
        if (typeof SystemInfo !== "undefined") {
            SystemInfo.fetch();
        }
    }

    onVisibleChanged: {
        if (visible) { activateTab(); biteUpdateProc.running = true; }
    }

    Component.onCompleted: {
        biteUpdateProc.running = true;
        if (visible) activateTab();
    }

    GuideScrollView {
        rootObj: aboutTabRoot.rootObj
        edgeMargin: 0
        bottomEdgeMargin: 0
        leftPadding: rootObj.s(24)
        rightPadding: rootObj.s(24)
        topPadding: rootObj.s(16)
        bottomPadding: rootObj.s(32)
        spacing: rootObj.s(24)

            Item {
                id: headerArea
                Layout.fillWidth: true
                Layout.topMargin: rootObj.s(12)
                Layout.bottomMargin: rootObj.s(8)
                implicitHeight: Math.max(brandingContainer.implicitHeight, updatePanelLoader.item ? updatePanelLoader.item.implicitHeight : 0)

                readonly property real brandingW: rootObj.s(220)
                readonly property real panelW: rootObj.s(275)
                readonly property real gapW: rootObj.s(28)

                readonly property real collapsedX: (width - brandingW) / 2
                readonly property real expandedX: (width - (brandingW + gapW + panelW)) / 2

                Item {
                    id: brandingContainer
                    width: headerArea.brandingW
                    implicitHeight: brandingCol.implicitHeight
                    anchors.verticalCenter: parent.verticalCenter
                    x: headerArea.collapsedX + (headerArea.expandedX - headerArea.collapsedX) * aboutTabRoot.updateTransitionProgress

                    ColumnLayout {
                        id: brandingCol
                        anchors.centerIn: parent
                        spacing: rootObj.s(10)

                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            width: rootObj.s(160)
                            height: width

                            Image {
                                id: aboutLogo
                                anchors.fill: parent
                                source: "file://" + (typeof Caching !== "undefined" && Caching.serpantinumDir ? Caching.serpantinumDir : (rootObj && rootObj.appPaths ? rootObj.appPaths.serpantinumDir : "")) + "/assets/logo.svg"
                                sourceSize: Qt.size(Math.ceil(rootObj.s(160) * Screen.devicePixelRatio), Math.ceil(rootObj.s(160) * Screen.devicePixelRatio))
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                antialiasing: true
                                visible: false
                            }

                            MultiEffect {
                                anchors.fill: parent
                                source: aboutLogo
                                brightness: 1.0
                                colorization: 1.0
                                colorizationColor: ThemeBackend.mauve
                                autoPaddingEnabled: false
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: rootObj.s(4)

                            Text {
                                text: I18n.t("guide.about.title")
                                font.family: ThemeBackend.fontFamily
                                font.weight: Font.Bold
                                font.pixelSize: rootObj.s(22)
                                color: ThemeBackend.text
                                Layout.alignment: Qt.AlignHCenter
                            }

                            Text {
                                text: I18n.t("guide.about.version_by", {
                                    version: (Updater.localVersion !== "..." ? Updater.localVersion : (rootObj.dotsVersion !== "Loading..." && rootObj.dotsVersion !== I18n.t("guide.about.loading") ? rootObj.dotsVersion : "2.0.0")),
                                    author: "@ilyamiro"
                                })
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: rootObj.s(13)
                                color: ThemeBackend.subtext0
                                Layout.alignment: Qt.AlignHCenter
                            }

                            Text {
                                text: "BITE-OS rice \u00b7 GLITCH-BITE-404"
                                font.family: ThemeBackend.fontFamily
                                font.weight: Font.Bold
                                font.pixelSize: rootObj.s(12)
                                color: ThemeBackend.green
                                Layout.alignment: Qt.AlignHCenter
                            }

                            Text {
                                text: "github.com/GLITCH-BITE-404/BITE-OS"
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: rootObj.s(11)
                                color: ThemeBackend.subtext0
                                Layout.alignment: Qt.AlignHCenter
                            }
                        }
                    }
                }

                Loader {
                    id: updatePanelLoader
                    active: aboutTabRoot.showUpdatePanel || aboutTabRoot.updateTransitionProgress > 0.001
                    visible: active
                    width: headerArea.panelW
                    anchors.verticalCenter: parent.verticalCenter
                    x: brandingContainer.x + brandingContainer.width + headerArea.gapW
                    sourceComponent: Item {
                        id: updatePanel
                        width: headerArea.panelW
                        implicitHeight: updateCol.implicitHeight
                        visible: opacity > 0.001
                        opacity: aboutTabRoot.updateTransitionProgress
                        transform: Translate { x: rootObj.s(16) * (1.0 - aboutTabRoot.updateTransitionProgress) }

                        ColumnLayout {
                            id: updateCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: rootObj.s(12)

                            Text {
                                Layout.alignment: Qt.AlignLeft
                                Layout.bottomMargin: rootObj.s(4)
                                text: aboutTabRoot.biteUpdate
                                      ? ("Update available  " + aboutTabRoot.biteRemote)
                                      : (aboutTabRoot.biteChecked ? "BITE-OS is up to date"
                                                                  : "checking for updates…")
                                font.family: ThemeBackend.fontFamily
                                font.weight: Font.Bold
                                font.pixelSize: rootObj.s(18)
                                color: ThemeBackend.mauve
                            }

                            ClickButton {
                                Layout.fillWidth: true
                                Layout.preferredHeight: rootObj.s(36)
                                horizontalPadding: rootObj.s(14)
                                cornerRadius: ThemeBackend.borderRadius
                                buttonText: "Changelog"
                                textFontSize: rootObj.s(12)
                                buttonIcon: "󰈙"
                                iconFontSize: rootObj.s(16)
                                accentColor: ThemeBackend.surface0
                                textColor: ThemeBackend.text

                                onTriggered: AppMatcher.execDetached(["xdg-open", "https://github.com/ilyamiro/serpantinum/blob/master/CHANGELOG.md"])
                            }

                            FillButton {
                                Layout.fillWidth: true
                                Layout.preferredHeight: rootObj.s(38)
                                buttonText: "BITE-OS Update"
                                buttonIcon: "󰚰"
                                accentColor: ThemeBackend.green
                                baseColor: ThemeBackend.surface0
                                hoverColor: Qt.alpha(ThemeBackend.green, 0.15)
                                textColor: ThemeBackend.green
                                filledTextColor: ThemeBackend.crust
                                cornerRadius: ThemeBackend.borderRadius
                                textFontSize: rootObj.s(12)
                                iconFontSize: rootObj.s(16)
                                fillDuration: 1200

                                onTriggered: {
                                    Quickshell.execDetached(["bash", "-c", "kitty -e bite-os-update || ${TERMINAL:-xterm} -e bite-os-update"]);
                                    rootObj.dismissHost();
                                }
                            }
                        }
                    }
                }
            }

            Loader {
                active: Updater.state === "rolled_back"
                visible: active
                Layout.fillWidth: true
                Layout.bottomMargin: active ? -rootObj.s(14) : 0
                sourceComponent: Rectangle {
                    implicitHeight: rollbackRow.implicitHeight + rootObj.s(20)
                    radius: ThemeBackend.borderRadius
                    color: Qt.alpha(ThemeBackend.peach, 0.14)

                    RowLayout {
                        id: rollbackRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: rootObj.s(14)
                        anchors.rightMargin: rootObj.s(10)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: rootObj.s(12)

                        Rectangle {
                            Layout.preferredWidth: rootObj.s(32)
                            Layout.preferredHeight: rootObj.s(32)
                            Layout.alignment: Qt.AlignVCenter
                            radius: ThemeBackend.borderRadius
                            color: Qt.alpha(ThemeBackend.peach, 0.2)

                            Text {
                                anchors.centerIn: parent
                                text: "󰀦"
                                font.family: ThemeBackend.iconFont
                                font.pixelSize: rootObj.s(16)
                                color: ThemeBackend.peach
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: I18n.t("updater.about.rolled_back", { version: Updater.rolledBackFrom, old: Updater.rolledBackTo }) || ("Version " + Updater.rolledBackFrom + " didn't start, so Serpantinum went back to " + Updater.rolledBackTo + ".")
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: rootObj.s(12)
                            color: ThemeBackend.text
                        }

                        ClickButton {
                            Layout.preferredHeight: rootObj.s(32)
                            horizontalPadding: rootObj.s(10)
                            cornerRadius: ThemeBackend.borderRadius
                            buttonText: I18n.t("updater.about.show_log") || "Show log"
                            textFontSize: rootObj.s(12)
                            accentColor: ThemeBackend.surface0
                            textColor: ThemeBackend.text
                            onTriggered: Updater.openLog()
                        }

                        ClickButton {
                            Layout.preferredHeight: rootObj.s(32)
                            horizontalPadding: rootObj.s(10)
                            cornerRadius: ThemeBackend.borderRadius
                            buttonText: I18n.t("updater.about.dismiss") || "Dismiss"
                            textFontSize: rootObj.s(12)
                            accentColor: ThemeBackend.surface0
                            textColor: ThemeBackend.subtext0
                            onTriggered: Updater.dismissRollback()
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: rootObj.s(16)

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: rootObj.s(6)

                    Repeater {
                        id: hwRepeater
                        model: 5

                        Rectangle {
                            required property int index

                            Layout.fillWidth: true
                            implicitHeight: rowHwLayout.implicitHeight + rootObj.s(20)
                            radius: ThemeBackend.borderRadius
                            color: gf1.active ? "transparent" : Qt.alpha(ThemeBackend.surface0, 0.4)

                            GlassFill {
                                id: gf1
                                anchors.fill: parent
                                radius: parent.radius
                                tintColor: Qt.alpha(ThemeBackend.surface0, 0.4)
                                tintAmount: 0.25
                            }

                            RowLayout {
                                id: rowHwLayout
                                anchors.left: parent.left
                                anchors.leftMargin: rootObj.s(14)
                                anchors.right: parent.right
                                anchors.rightMargin: rootObj.s(14)
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: rootObj.s(12)

                                IconButton {
                                    enabled: false
                                    size: rootObj.s(32)
                                    Layout.preferredWidth: rootObj.s(32)
                                    Layout.preferredHeight: rootObj.s(32)
                                    Layout.alignment: Qt.AlignVCenter
                                    cornerRadius: ThemeBackend.borderRadius
                                    buttonIcon: index === 0 ? "󰌢" : (index === 1 ? "󰻠" : (index === 2 ? "󰢮" : (index === 3 ? "󰍛" : "󰋊")))
                                    iconFontSize: rootObj.s(16)
                                    accentColor: ThemeBackend.surface0
                                    textColor: "#ffffff"
                                }

                                MarqueeText {
                                    text: index === 0 ? I18n.t("guide.about.hardware.device_name")
                                        : (index === 1 ? I18n.t("guide.about.hardware.processor")
                                        : (index === 2 ? I18n.t("guide.about.hardware.graphics")
                                        : (index === 3 ? I18n.t("guide.about.hardware.memory")
                                        : I18n.t("guide.about.hardware.disk_capacity"))))
                                    font.pixelSize: rootObj.s(12)
                                    color: ThemeBackend.text
                                    Layout.preferredWidth: rootObj.s(105)
                                    Layout.maximumWidth: rootObj.s(105)
                                    horizontalAlignment: Text.AlignLeft
                                    active: aboutTabRoot.visible && (!rootObj || rootObj.visible)
                                    marqueeSpacing: rootObj.s(30)
                                }

                                MarqueeText {
                                    text: {
                                        if (typeof SystemInfo === "undefined") return I18n.t("guide.about.unknown");
                                        if (index === 0) return SystemInfo.hostname !== "" ? SystemInfo.hostname : I18n.t("guide.about.unknown");
                                        if (index === 1) return SystemInfo.cpuModel !== "" ? SystemInfo.cpuModel + (SystemInfo.cpuCores > 0 ? " (" + SystemInfo.cpuCores + ")" : "") : I18n.t("guide.about.unknown");
                                        if (index === 2) return SystemInfo.gpuModel !== "" ? SystemInfo.gpuModel : I18n.t("guide.about.unknown");
                                        if (index === 3) return SystemInfo.totalRamGb > 0 ? SystemInfo.totalRamGb + " GB" : I18n.t("guide.about.unknown");
                                        return SystemInfo.diskTotalGb > 0 ? SystemInfo.diskUsedGb + " / " + SystemInfo.diskTotalGb + " GB" : I18n.t("guide.about.unknown");
                                    }
                                    font.pixelSize: rootObj.s(12)
                                    color: ThemeBackend.subtext0
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignRight
                                    active: aboutTabRoot.visible && (!rootObj || rootObj.visible)
                                    marqueeSpacing: rootObj.s(30)
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: rootObj.s(6)

                    Repeater {
                        id: sysRepeater
                        model: 6

                        Rectangle {
                            required property int index

                            Layout.fillWidth: true
                            implicitHeight: rowSysLayout.implicitHeight + rootObj.s(20)
                            radius: ThemeBackend.borderRadius
                            color: gf2.active ? "transparent" : Qt.alpha(ThemeBackend.surface0, 0.4)

                            GlassFill {
                                id: gf2
                                anchors.fill: parent
                                radius: parent.radius
                                tintColor: Qt.alpha(ThemeBackend.surface0, 0.4)
                                tintAmount: 0.25
                            }

                            RowLayout {
                                id: rowSysLayout
                                anchors.left: parent.left
                                anchors.leftMargin: rootObj.s(14)
                                anchors.right: parent.right
                                anchors.rightMargin: rootObj.s(14)
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: rootObj.s(12)

                                IconButton {
                                    enabled: false
                                    size: rootObj.s(32)
                                    Layout.preferredWidth: rootObj.s(32)
                                    Layout.preferredHeight: rootObj.s(32)
                                    Layout.alignment: Qt.AlignVCenter
                                    cornerRadius: ThemeBackend.borderRadius
                                    buttonIcon: index === 0 ? "⛁" : (index === 1 ? "󰌽" : (index === 2 ? "󰧨" : (index === 3 ? "󰆍" : (index === 4 ? "󰔛" : ""))))
                                    iconFontSize: rootObj.s(16)
                                    accentColor: ThemeBackend.surface0
                                    textColor: "#ffffff"

                                    Image {
                                        anchors.centerIn: parent
                                        width: rootObj.s(22)
                                        height: width
                                        visible: index === 5
                                        source: index === 5 ? "file://" + Caching.serpantinumDir + "/assets/bite-os-icon.png" : ""
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        mipmap: true
                                    }
                                }

                                MarqueeText {
                                    text: index === 0 ? I18n.t("guide.about.system.os_name")
                                        : (index === 1 ? I18n.t("guide.about.system.kernel_version")
                                        : (index === 2 ? I18n.t("guide.about.system.desktop")
                                        : (index === 3 ? I18n.t("guide.about.system.shell")
                                        : (index === 4 ? I18n.t("guide.about.system.uptime") : "BITE-OS"))))
                                    font.pixelSize: rootObj.s(12)
                                    color: ThemeBackend.text
                                    Layout.preferredWidth: rootObj.s(105)
                                    Layout.maximumWidth: rootObj.s(105)
                                    horizontalAlignment: Text.AlignLeft
                                    active: aboutTabRoot.visible && (!rootObj || rootObj.visible)
                                    marqueeSpacing: rootObj.s(30)
                                }

                                MarqueeText {
                                    text: {
                                        if (index === 5) return aboutTabRoot.biteLocal !== "" ? aboutTabRoot.biteLocal : I18n.t("guide.about.unknown");
                                        if (typeof SystemInfo === "undefined") return index === 0 ? I18n.t("guide.about.system.default_os") : I18n.t("guide.about.unknown");
                                        if (index === 0) return SystemInfo.osName !== "" ? SystemInfo.osName : I18n.t("guide.about.system.default_os");
                                        if (index === 1) return SystemInfo.kernelVersion !== "" ? SystemInfo.kernelVersion : I18n.t("guide.about.unknown");
                                        if (index === 2) return SystemInfo.desktopEnv !== "" ? SystemInfo.desktopEnv : I18n.t("guide.about.unknown");
                                        if (index === 3) return SystemInfo.shell !== "" ? SystemInfo.shell : I18n.t("guide.about.unknown");
                                        return SystemInfo.uptime !== "" ? SystemInfo.uptime : I18n.t("guide.about.unknown");
                                    }
                                    font.pixelSize: rootObj.s(12)
                                    color: ThemeBackend.subtext0
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignRight
                                    active: aboutTabRoot.visible && (!rootObj || rootObj.visible)
                                    marqueeSpacing: rootObj.s(30)
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: rootObj.s(12)

                ClickButton {
                    Layout.preferredWidth: rootObj.s(260)
                    Layout.preferredHeight: rootObj.s(42)
                    horizontalPadding: rootObj.s(14)
                    cornerRadius: ThemeBackend.borderRadius
                    buttonText: I18n.t("guide.about.github_repo")
                    textFontSize: rootObj.s(13)
                    buttonIcon: "󰊤"
                    iconFontSize: rootObj.s(16)
                    accentColor: ThemeBackend.surface0
                    textColor: ThemeBackend.text

                    onTriggered: AppMatcher.execDetached(["xdg-open", "https://github.com/ilyamiro/serpantinum"])
                }

                ClickButton {
                    Layout.preferredWidth: rootObj.s(260)
                    Layout.preferredHeight: rootObj.s(42)
                    horizontalPadding: rootObj.s(14)
                    cornerRadius: ThemeBackend.borderRadius
                    buttonText: "GLITCH-BITE-404/BITE-OS"
                    textFontSize: rootObj.s(13)
                    buttonIcon: "󰊤"
                    iconFontSize: rootObj.s(16)
                    accentColor: ThemeBackend.surface0
                    textColor: ThemeBackend.green

                    onTriggered: Quickshell.execDetached(["xdg-open", "https://github.com/GLITCH-BITE-404/BITE-OS"])
                }
            }
        }
    }
