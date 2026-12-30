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

    signal picked(value: string)
    signal shown

    Layout.fillWidth: true
    implicitHeight: content.implicitHeight + Tokens.padding.medium * 2

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Tokens.padding.medium
        anchors.leftMargin: Tokens.padding.largeIncreased
        anchors.rightMargin: Tokens.padding.largeIncreased
        spacing: Tokens.spacing.small

        RowLayout {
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

            TextButton {
                text: qsTr("Show me")
                type: TextButton.Tonal
                onClicked: root.shown()
            }
        }

        GridLayout {
            id: grid

            Layout.fillWidth: true
            columns: root.columns
            columnSpacing: Tokens.spacing.small
            rowSpacing: Tokens.spacing.small

            Repeater {
                model: root.options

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
        }
    }
}
