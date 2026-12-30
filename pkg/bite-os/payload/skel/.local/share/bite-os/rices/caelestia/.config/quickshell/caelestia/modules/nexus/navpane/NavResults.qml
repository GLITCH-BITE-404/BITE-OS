pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.services
import qs.modules.nexus

VerticalFadeFlickable {
    id: root

    required property NexusState nState
    readonly property var results: nState.searchOpen ? SearchRegistry.find(nState.searchText) : []

    signal opened

    function go(entry: var): void {
        if (nState.currentPageIdx !== entry.page)
            nState.currentPageIdx = entry.page;
        const stack = nState.subPageIdxStack;
        if (entry.sub > 0 && stack[stack.length - 1] !== entry.sub)
            nState.openSubPage(entry.sub);
        if (entry.fold)
            BiteStyle.unfolded = entry.fold;
        opened();
    }

    contentHeight: content.implicitHeight

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Tokens.spacing.extraSmall

        StyledText {
            Layout.fillWidth: true
            Layout.margins: Tokens.padding.large
            visible: root.results.length === 0
            text: qsTr("Nothing found")
            color: Colours.palette.m3onSurfaceVariant
            horizontalAlignment: Text.AlignHCenter
        }

        Repeater {
            model: root.results

            StyledRect {
                id: item

                required property var modelData
                required property int index

                Layout.fillWidth: true
                implicitHeight: layout.implicitHeight + Tokens.padding.large * 2
                color: Colours.layer(Colours.palette.m3surfaceContainerHigh, 2)
                topLeftRadius: index === 0 ? Tokens.rounding.extraLarge : Tokens.rounding.extraSmall
                topRightRadius: topLeftRadius
                bottomLeftRadius: index === root.results.length - 1 ? Tokens.rounding.extraLarge : Tokens.rounding.extraSmall
                bottomRightRadius: bottomLeftRadius

                StateLayer {
                    anchors.fill: parent
                    topLeftRadius: parent.topLeftRadius
                    topRightRadius: parent.topRightRadius
                    bottomLeftRadius: parent.bottomLeftRadius
                    bottomRightRadius: parent.bottomRightRadius
                    onClicked: root.go(item.modelData)
                }

                RowLayout {
                    id: layout

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: Tokens.padding.large
                    spacing: Tokens.spacing.medium

                    MaterialIcon {
                        text: item.modelData.icon
                        color: Colours.palette.m3primary
                        fontStyle: Tokens.font.icon.medium
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            Layout.fillWidth: true
                            text: item.modelData.label
                            font: Tokens.font.body.medium
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: item.modelData.description
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
