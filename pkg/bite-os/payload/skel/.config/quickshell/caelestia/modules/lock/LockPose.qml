pragma ComponentBehavior: Bound

import "center"
import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

Item {
    id: root

    property var lock: null
    property bool real: false
    readonly property real cardHeight: height * Tokens.sizes.lock.heightMult
    readonly property real centerScale: Math.min(1, height / 1440)
    readonly property int centerWidth: Tokens.sizes.lock.centerWidth * centerScale

    component Panel: StyledRect {
        property alias icon: glyph.text

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Tokens.rounding.extraLarge
        color: Qt.alpha(Colours.palette.m3surfaceContainer, Colours.transparency.enabled ? 0.55 : 0.92)
        border.width: 1
        border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.40)

        MaterialIcon {
            id: glyph

            anchors.centerIn: parent
            color: Colours.palette.m3outlineVariant
            fontStyle: Tokens.font.icon.builders.extraLarge.scale(2).build()
        }
    }

    Component {
        id: realInput

        PasswordInput {
            centerScale: Math.max(0.8, root.centerScale)
            centerWidth: root.centerWidth
            lock: root.lock
        }
    }

    Component {
        id: idleInput

        StyledRect {
            implicitWidth: idleRow.implicitWidth + Tokens.padding.large * 2
            implicitHeight: idleRow.implicitHeight + Tokens.padding.medium * 2
            radius: Tokens.rounding.full
            color: Colours.tPalette.m3surfaceContainer

            RowLayout {
                id: idleRow

                anchors.centerIn: parent
                spacing: Tokens.spacing.large

                MaterialIcon {
                    text: "lock"
                    color: Colours.palette.m3onSurfaceVariant
                }

                StyledText {
                    text: qsTr("Enter your password")
                    color: Colours.palette.m3onSurface
                }

                MaterialIcon {
                    text: "arrow_forward"
                    color: Colours.palette.m3onSurfaceVariant
                }
            }
        }
    }

    StyledRect {
        anchors.centerIn: parent
        width: root.cardHeight * Tokens.sizes.lock.ratio
        height: root.cardHeight
        radius: Tokens.rounding.extraLarge * 1.5
        color: Qt.alpha(Colours.palette.m3surface, Colours.transparency.enabled ? 0.55 : 0.88)
        border.width: 1
        border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.35)

        RowLayout {
            id: card

            anchors.fill: parent
            anchors.margins: Tokens.padding.extraLargeIncreased / 2
            spacing: Tokens.spacing.largeIncreased * 2

            ColumnLayout {
                Layout.preferredWidth: 1
                Layout.fillWidth: true
                spacing: Tokens.spacing.medium

                Loader {
                    Layout.fillWidth: true
                    active: root.real
                    visible: active
                    sourceComponent: WeatherInfo {
                        rootHeight: card.height
                    }
                }

                Loader {
                    Layout.fillWidth: true
                    active: root.real
                    visible: active
                    sourceComponent: Fetch {
                        rootHeight: card.height
                    }
                }

                Loader {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    active: root.real
                    visible: active
                    sourceComponent: Media {
                        lock: root.lock
                    }
                }

                Panel {
                    visible: !root.real
                    icon: "partly_cloudy_day"
                }

                Panel {
                    visible: !root.real
                    icon: "terminal"
                }

                Panel {
                    visible: !root.real
                    icon: "music_note"
                }
            }

            ColumnLayout {
                Layout.preferredWidth: root.centerWidth
                Layout.fillWidth: false
                Layout.fillHeight: true
                spacing: Tokens.spacing.largeIncreased

                Clock {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: Tokens.padding.large
                    centerScale: root.centerScale
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Time.format("dddd • d MMM").toUpperCase()
                    font: Tokens.font.title.builders.medium.weight(Font.DemiBold).build()
                }

                Loader {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: Tokens.spacing.extraLarge
                    Layout.bottomMargin: Tokens.spacing.large
                    active: root.real
                    visible: active
                    sourceComponent: ProfilePic {
                        centerWidth: root.centerWidth
                    }
                }

                StyledRect {
                    visible: !root.real
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: Tokens.spacing.extraLarge
                    Layout.bottomMargin: Tokens.spacing.large
                    implicitWidth: root.centerWidth / 2
                    implicitHeight: implicitWidth
                    radius: width / 2
                    color: Colours.palette.m3primaryContainer

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "person"
                        color: Colours.palette.m3onPrimaryContainer
                        fontStyle: Tokens.font.icon.builders.extraLarge.scale(3).build()
                    }
                }

                Loader {
                    Layout.alignment: Qt.AlignHCenter
                    sourceComponent: root.lock ? realInput : idleInput
                }

                Item {
                    Layout.fillHeight: true
                }
            }

            ColumnLayout {
                Layout.preferredWidth: 1
                Layout.fillWidth: true
                spacing: Tokens.spacing.medium

                Resources {
                    Layout.fillWidth: true
                }

                Panel {
                    icon: root.real ? "" : "notifications"

                    Loader {
                        anchors.fill: parent
                        active: root.real
                        sourceComponent: Item {
                            NotifDock {
                                lock: root.lock
                            }
                        }
                    }
                }
            }
        }
    }
}
