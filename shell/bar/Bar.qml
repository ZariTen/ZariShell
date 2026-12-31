import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import qs

// Top panel across all monitors: workspaces & windows, media, system status, clock.
Scope {
    id: root

    readonly property alias windows: bars.instances
    property var sink: Pipewire.defaultAudioSink

    // -- Visual tree --------------------------------------------------------
    Variants {
        id: bars
        model: Quickshell.screens

        PanelWindow {
            id: bar

            required property var modelData
            readonly property var monitor: Hyprland.monitorFor(modelData)

            screen: modelData
            color: "transparent"
            implicitHeight: Theme.barSpace + Theme.shadowRoom
            exclusiveZone: Theme.barSpace
            // Only the bar band takes input; the shadow room below passes
            // clicks through, and modal panels suppress bar input while open
            // and releasing focus so Hyprland does not snap back to an older
            // workspace on close.
            mask: Region { item: ShellState.modalInputGuard ? null : band }

            anchors {
                top: true
                left: true
                right: true
            }

            WlrLayershell.namespace: "shell-bar"

            Item {
                id: band
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: Theme.barSpace
            }

            // Taskbar strip: along the top edge (full) or barMargin away from
            // the screen edges (floating). Hidden in pills style, where it
            // still marks the band the bar content is centered in.
            Surface {
                id: strip
                visible: !Theme.barPills
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.barMargin
                height: Theme.barHeight
                radius: Theme.barFloating ? Theme.barRadius : 0
                color: Theme.bar
                attachedTop: !Theme.barFloating
                attachedSides: !Theme.barFloating
                shadow: Theme.barFloating

                // Edge line along the bottom of an edge bar.
                Divider {
                    visible: !Theme.barFloating
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    strong: true
                }
            }

            // Pills style: one surface behind each group of bar content.
            Repeater {
                model: Theme.barPills ? [leftGroup, mediaButton, rightGroup] : []

                Surface {
                    required property Item modelData
                    visible: modelData.visible && modelData.width > 0
                    x: modelData.x - Theme.spacingS
                    y: Theme.barMargin
                    width: modelData.width + Theme.spacingS * 2
                    height: Theme.barHeight
                    radius: Theme.barRadius
                    color: Theme.bar
                    attachedTop: !Theme.barFloating
                    shadow: Theme.barFloating
                }
            }

            // -- Left: workspaces and window icons --------------------------
            RowLayout {
                id: leftGroup
                anchors.left: parent.left
                anchors.leftMargin: Theme.barMargin + Theme.spacingS
                anchors.verticalCenter: strip.verticalCenter
                spacing: Theme.spacingS

                Island {
                    spacing: Theme.spacingXs

                    Repeater {
                        model: Hyprland.workspaces

                        delegate: WorkspaceButton {
                            visible: bar.monitor !== null && modelData.monitor === bar.monitor && modelData.id > 0
                        }
                    }
                }

                BarWindowList {
                    monitor: bar.monitor
                }
            }

            // -- Center: media ----------------------------------------------
            BarMediaButton {
                id: mediaButton
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: strip.verticalCenter
            }

            // -- Right: notification area -----------------------------------
            RowLayout {
                id: rightGroup
                anchors.right: parent.right
                anchors.rightMargin: Theme.barMargin + Theme.spacingS
                anchors.verticalCenter: strip.verticalCenter
                spacing: Theme.spacingXs

                // System monitor indicator (CPU / RAM)
                Button {
                    implicitWidth: sysRow.implicitWidth + Theme.spacingS * 2
                    implicitHeight: Theme.barItemHeight
                    active: ShellState.panel === "sysmon"
                    onClicked: ShellState.toggle("sysmon")

                    RowLayout {
                        id: sysRow
                        anchors.centerIn: parent
                        spacing: Theme.spacingXs

                        MdIcon { codepoint: Icons.chip; font.pixelSize: Math.min(Theme.iconPx(14), Theme.barIconSize); color: Theme.accent }
                        StyledText { text: Math.round(SysStats.cpu * 100) + "%"; font.pixelSize: Theme.fontSmall }
                        MdIcon { Layout.leftMargin: Theme.spacingXs; codepoint: Icons.memory; font.pixelSize: Math.min(Theme.iconPx(14), Theme.barIconSize); color: Theme.accent }
                        StyledText { text: Math.round(SysStats.mem * 100) + "%"; font.pixelSize: Theme.fontSmall }
                    }
                }

                Island {
                    framed: true
                    spacing: Theme.spacingXs

                    Button {
                        id: trayToggle
                        visible: SystemTray.items.values.length > 0
                        implicitWidth: Theme.barTrayItemHeight
                        implicitHeight: Theme.barTrayItemHeight
                        active: ShellState.panel === "tray"
                        activeFocusOnTab: true
                        framed: activeFocus
                        Accessible.name: active ? qsTr("Hide tray apps") : qsTr("Show tray apps")
                        onClicked: {
                            ShellState.trayScreen = bar.screen;
                            ShellState.trayAnchorX = trayToggle.mapToItem(bar.contentItem, width / 2, height).x;
                            ShellState.toggle("tray");
                        }

                        MdIcon {
                            anchors.centerIn: parent
                            codepoint: trayToggle.active ? Icons.chevronUp : Icons.chevronDown
                            font.pixelSize: Theme.barIconSize
                        }
                    }

                    PrivacyIndicators {}
                    CapsLockIndicator {}

                    // Keyboard layout (with more than one); click for the next.
                    Button {
                        visible: KeyboardLayout.several
                        implicitWidth: layoutCode.implicitWidth + Theme.spacingS * 2
                        implicitHeight: Theme.barTrayItemHeight
                        onClicked: KeyboardLayout.next()

                        LayoutCode {
                            id: layoutCode
                            anchors.centerIn: parent
                        }
                    }

                    BarSystemStatus {
                        sink: root.sink
                    }

                    // Notification center (bell + unread badge)
                    Button {
                        implicitWidth: Theme.barTrayItemHeight
                        implicitHeight: Theme.barTrayItemHeight
                        active: ShellState.panel === "notifications"
                        onClicked: ShellState.toggle("notifications")

                        MdIcon {
                            anchors.centerIn: parent
                            codepoint: Notifs.unread > 0 ? Icons.bellBadge : Icons.bell
                            font.pixelSize: Theme.barIconSize
                            color: Notifs.unread > 0 ? Theme.accent : Theme.textSurface
                        }

                        Fill {
                            visible: Notifs.unread > 0
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: -Theme.spacingXs / 2
                            width: Math.max(15, badge.implicitWidth + Theme.spacingS - 1)
                            height: Theme.px(15)
                            role: "badge"
                            color: Theme.badge
                            bordered: true
                            scale: visible ? 1 : 0
                            Behavior on scale { NumberAnimation { duration: Theme.durMedium; easing.type: Easing.OutBack } }

                            StyledText {
                                id: badge
                                anchors.centerIn: parent
                                text: Notifs.unread > 9 ? "9+" : Notifs.unread
                                font.pixelSize: Theme.fontPx(9)
                                font.weight: Font.Bold
                            }
                        }
                    }
                }

                // Clock: inline time + date on compact bars, stacked time over date when tall enough.
                Button {
                    id: clockButton
                    objectName: "barClock"
                    readonly property bool stacked: Theme.barHeight >= (clockTime.implicitHeight + clockDate.implicitHeight + Theme.px(8))
                    implicitWidth: (stacked ? Math.ceil(Math.max(clockTime.implicitWidth, clockDate.implicitWidth)) : Math.ceil(clockTime.implicitWidth + clockDate.implicitWidth) + Theme.spacingXs) + Theme.spacingS * 2
                    implicitHeight: stacked ? Math.min(Theme.px(34), Theme.barHeight - Theme.px(6)) : Theme.barItemHeight
                    active: ShellState.panel === "calendar"
                    onClicked: ShellState.toggle("calendar")

                    GridLayout {
                        anchors.centerIn: parent
                        columns: clockButton.stacked ? 1 : 2
                        rowSpacing: Theme.px(-2)
                        columnSpacing: Theme.spacingXs

                        StyledText {
                            id: clockTime
                            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                            text: ClockFormat.time(ClockFormat.now)
                            font.pixelSize: Theme.fontBody
                        }
                        StyledText {
                            id: clockDate
                            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                            text: ClockFormat.date(ClockFormat.now, false)
                            font.pixelSize: Theme.fontSmall
                            color: clockButton.stacked ? Theme.textSurface : Theme.textSurfaceVariant
                        }
                    }
                }
            }
        }
    }

    // -- Background objects -------------------------------------------------
    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }
}
