pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

ConnectedRect {
    id: root

    property string kind
    property string label
    property string subtext
    property var options: []
    property string current
    property int columns: 3
    property bool shuffles: false

    readonly property bool open: BiteStyle.unfolded === kind
    readonly property string currentText: options.find(o => o.value === current)?.text ?? ""
    property real fold: open ? 1 : 0

    signal picked(value: string)
    signal shown

    Layout.fillWidth: true
    implicitHeight: content.implicitHeight + Tokens.padding.medium * 2

    Behavior on fold {
        Anim {}
    }

    StateLayer {
        anchors.bottomMargin: root.height - header.height - Tokens.padding.medium * 2
        onClicked: BiteStyle.unfolded = root.open ? "" : root.kind
    }

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Tokens.padding.medium
        anchors.leftMargin: Tokens.padding.largeIncreased
        anchors.rightMargin: Tokens.padding.largeIncreased
        spacing: Tokens.spacing.small * root.fold

        RowLayout {
            id: header

            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: root.label
                    font: Tokens.font.body.small
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.subtext
                    color: Colours.palette.m3outline
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                }
            }

            StyledText {
                text: root.currentText
                color: Colours.palette.m3primary
                font: Tokens.font.label.medium
            }

            TextButton {
                visible: root.shuffles
                text: qsTr("Random")
                type: root.current === "random" ? TextButton.Filled : TextButton.Tonal
                onClicked: root.picked(root.current === "random" ? BiteStyle.unlockFx : "random")
            }

            TextButton {
                text: qsTr("Show me")
                type: TextButton.Tonal
                onClicked: root.shown()
            }

            MaterialIcon {
                text: "expand_more"
                rotation: 180 * root.fold
                color: Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: grid.implicitHeight * root.fold
            visible: root.fold > 0
            opacity: root.fold
            clip: root.fold < 1

            GridLayout {
                id: grid

                width: parent.width
                columns: root.columns
                columnSpacing: Tokens.spacing.small
                rowSpacing: Tokens.spacing.small

                Repeater {
                    model: root.fold > 0 ? root.options : []

                    FxTile {
                        required property var modelData

                        Layout.preferredWidth: (content.width - grid.columnSpacing * (root.columns - 1)) / root.columns
                        kind: root.kind
                        value: modelData.value
                        label: modelData.text
                        selected: root.current === modelData.value
                        onPicked: root.picked(modelData.value)
                    }
                }

                Repeater {
                    model: (root.columns - root.options.length % root.columns) % root.columns

                    Item {
                        Layout.preferredWidth: (content.width - grid.columnSpacing * (root.columns - 1)) / root.columns
                    }
                }
            }
        }
    }
}
