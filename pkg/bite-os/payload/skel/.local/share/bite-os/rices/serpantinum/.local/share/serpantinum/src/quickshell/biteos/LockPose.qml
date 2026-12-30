import QtQuick
import QtQuick.Effects
import Quickshell
import "../"
import "../lock/redactor"

Item {
    id: root

    property string kind: "lock"
    property var screen: null
    readonly property var safe: ["clock", "user", "avatar", "lockstatus", "password", "keyboard", "battery", "fingerprint",
        "widget:clock", "widget:cpu", "widget:ram", "widget:temp", "widget:disk", "widget:battery"]

    QtObject {
        id: fakeCtx
        readonly property string currentUser: I18n.t("lock.default_user")
        readonly property string faceIconPath: ""
        readonly property bool backdropSettled: true
        readonly property bool skipIntroAnim: true
        readonly property bool isPlayingIntro: false
        readonly property bool isUnlocking: false
        property bool inputActive: true
        property bool powerMenuOpen: false
        readonly property var surface: ({ screen: null })
        readonly property QtObject rootLock: QtObject {
            readonly property bool locked: true
        }
        readonly property QtObject root: QtObject {
            readonly property bool isDesktop: false
            readonly property bool fingerprintAvailable: LockLayoutStore.fingerprintSupported
            readonly property int fingerprintMaxAttempts: 5
        }
        readonly property QtObject lockUI: QtObject {
            property bool failed: false
            property bool authenticating: false
            property bool lockedOut: false
            property string passwordText: ""
            property string statusText: I18n.t("lock.status.locked")
            readonly property int fpFailures: 0
            readonly property string fpState: "ready"
            readonly property string fpLabel: I18n.t("lock.fingerprint.ready")
            function submitPassword(text) {}
        }
        readonly property QtObject idleTimer: QtObject {
            function restart() {}
        }
        function restoreFocus() {}
    }

    component SafeView: Item {
        id: safeView
        property string scope: "screen"

        LockLayoutView {
            id: layoutView
            anchors.fill: parent
            scope: safeView.scope
            ctx: fakeCtx
            function tidy() {
                for (const c of layoutView.children)
                    if (c.sType !== undefined) c.visible = root.safe.indexOf(c.sType) >= 0;
            }
            onChildrenChanged: tidy()
            Component.onCompleted: tidy()
        }

        Repeater {
            model: LockLayoutStore.modelFor(safeView.scope)
            Rectangle {
                visible: root.safe.indexOf(model.itype) < 0
                x: model.ix
                y: model.iy
                width: model.iw
                height: model.ih
                radius: ThemeBackend.borderRadius
                color: Qt.alpha(ThemeBackend.surface1, 0.5)
            }
        }
    }

    Image {
        anchors.fill: parent
        source: "file://" + Caching.getCacheDir("wallpaper") + "/current_wallpaper_" + (root.screen ? root.screen.name : "") + ".png"
        fillMode: Image.PreserveAspectCrop
        layer.enabled: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            blurEnabled: true
            blur: root.kind === "login" ? 1 : 0.6
            blurMax: 64
            brightness: -0.15
        }
    }

    Item {
        width: LockLayoutStore.refW
        height: LockLayoutStore.refH
        anchors.centerIn: parent
        scale: Math.min(root.width / width, root.height / height)

        SafeView {
            anchors.fill: parent
            visible: root.kind === "lock"
            scope: "screen"
        }

        Rectangle {
            visible: root.kind === "login"
            x: LockLayoutStore.panelX >= 0 ? LockLayoutStore.panelX : (LockLayoutStore.refW - width) / 2
            y: LockLayoutStore.panelY >= 0 ? LockLayoutStore.panelY : (LockLayoutStore.refH - height) / 2
            width: LockLayoutStore.panelW
            height: LockLayoutStore.panelH
            radius: ThemeBackend.borderRadius * 1.5
            color: Qt.alpha(ThemeBackend.surface0, ThemeBackend.elementOpacity * LockLayoutStore.panelOpacity)
            clip: true

            SafeView {
                anchors.fill: parent
                scope: "panel"
            }
        }
    }
}
