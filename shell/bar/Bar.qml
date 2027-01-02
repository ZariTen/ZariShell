import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import qs

// Panel bar across all monitors (top, bottom, left, or right): workspaces & windows, media, system status, clock.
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
            implicitWidth: Theme.barVertical ? Theme.barSpace + Theme.shadowRoom : 0
            implicitHeight: Theme.barVertical ? 0 : Theme.barSpace + Theme.shadowRoom
            exclusiveZone: Theme.barSpace
            // Only the bar band takes input; the shadow room on the desktop
            // side passes clicks through, and modal panels suppress bar input
            // while open and releasing focus so Hyprland does not snap back to
            // an older workspace on close.
            mask: Region { item: ShellState.modalInputGuard ? null : band }

            anchors {
                top: Theme.barPosition !== "bottom"
                bottom: Theme.barPosition !== "top"
                left: Theme.barPosition !== "right"
                right: Theme.barPosition !== "left"
            }

            WlrLayershell.namespace: "shell-bar"

            Item {
                id: band
                objectName: "barBand"
                x: Theme.barPosition === "right" ? parent.width - width : 0
                y: Theme.barPosition === "bottom" ? parent.height - height : 0
                width: Theme.barVertical ? Theme.barSpace : parent.width
                height: Theme.barVertical ? parent.height : Theme.barSpace
            }

            // Taskbar strip: along the chosen screen edge (full) or barMargin
            // away from the screen edges (floating). Hidden in pills style,
            // where it still marks the band the bar content is centered in.
            Surface {
                id: strip
                objectName: "barStrip"
                visible: !Theme.barPills
                x: Theme.barPosition === "right" ? parent.width - Theme.barMargin - width : Theme.barMargin
                y: Theme.barPosition === "bottom" ? parent.height - Theme.barMargin - height : Theme.barMargin
                width: Theme.barVertical ? Theme.barHeight : Math.max(0, parent.width - Theme.barMargin * 2)
                height: Theme.barVertical ? Math.max(0, parent.height - Theme.barMargin * 2) : Theme.barHeight
                radius: Theme.barFloating ? Theme.barRadius : 0
                color: Theme.bar
                attachedTop: !Theme.barFloating && Theme.barPosition !== "bottom"
                attachedBottom: !Theme.barFloating && Theme.barPosition !== "top"
                attachedLeft: !Theme.barFloating && Theme.barPosition !== "right"
                attachedRight: !Theme.barFloating && Theme.barPosition !== "left"
                shadow: Theme.barFloating

                // Edge line along the desktop-facing edge of a docked bar.
                Divider {
                    visible: !Theme.barFloating
                    x: Theme.barPosition === "left" ? parent.width - 1 : 0
                    y: Theme.barPosition === "top" ? parent.height - 1 : 0
                    width: Theme.barVertical ? 1 : parent.width
                    height: Theme.barVertical ? parent.height : 1
                    strong: true
                }
            }

            // Pills style: one surface behind each group of bar content.
            Repeater {
                model: Theme.barPills ? [startGroup, mediaButton, endGroup] : []

                Surface {
                    required property Item modelData
                    visible: modelData.visible && (Theme.barVertical ? modelData.height > 0 : modelData.width > 0)
                    x: Theme.barVertical ? strip.x : modelData.x - Theme.spacingS
                    y: Theme.barVertical ? modelData.y - Theme.spacingS : strip.y
                    width: Theme.barVertical ? Theme.barHeight : modelData.width + Theme.spacingS * 2
                    height: Theme.barVertical ? modelData.height + Theme.spacingS * 2 : Theme.barHeight
                    radius: Theme.barRadius
                    color: Theme.bar
                    attachedTop: !Theme.barFloating && Theme.barPosition === "top"
                    attachedBottom: !Theme.barFloating && Theme.barPosition === "bottom"
                    attachedLeft: !Theme.barFloating && Theme.barPosition === "left"
                    attachedRight: !Theme.barFloating && Theme.barPosition === "right"
                    shadow: Theme.barFloating
                }
            }

            // -- Start (left / top): workspaces and window icons ------------
            GridLayout {
                id: startGroup
                objectName: "barStartGroup"
                x: Theme.barVertical ? Math.round(strip.x + (strip.width - width) / 2) : Theme.barMargin + Theme.spacingS
                y: Theme.barVertical ? Theme.barMargin + Theme.spacingS : Math.round(strip.y + (strip.height - height) / 2)
                columns: Theme.barVertical ? 1 : 999
                rowSpacing: Theme.spacingS
                columnSpacing: Theme.spacingS

                Island {
                    Layout.alignment: Qt.AlignCenter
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
                objectName: "barMediaButton"
                x: Theme.barVertical ? Math.round(strip.x + (strip.width - width) / 2) : Math.round((bar.width - width) / 2)
                y: Theme.barVertical ? Math.round((bar.height - height) / 2) : Math.round(strip.y + (strip.height - height) / 2)
            }

            // -- End (right / bottom): notification area --------------------
            GridLayout {
                id: endGroup
                objectName: "barEndGroup"
                x: Theme.barVertical ? Math.round(strip.x + (strip.width - width) / 2) : bar.width - Theme.barMargin - Theme.spacingS - width
                y: Theme.barVertical ? bar.height - Theme.barMargin - Theme.spacingS - height : Math.round(strip.y + (strip.height - height) / 2)
                columns: Theme.barVertical ? 1 : 999
                rowSpacing: Theme.spacingXs
                columnSpacing: Theme.spacingXs

                // System monitor indicator (CPU / RAM)
                Button {
                    id: sysButton
                    readonly property int verticalTextWidth: Math.max(Theme.px(16), Theme.barTrayHeight - Theme.px(4))
                    readonly property int verticalTextSize: Math.min(Theme.fontSmall, Math.max(Theme.px(8), Math.round(Theme.barTrayHeight * 0.36)))
                    Layout.alignment: Qt.AlignCenter
                    implicitWidth: Theme.barVertical ? Theme.barTrayHeight : sysLayout.implicitWidth + Theme.spacingS * 2
                    implicitHeight: Theme.barVertical ? sysLayout.implicitHeight + Theme.spacingXs * 2 : Theme.barItemHeight
                    active: ShellState.panel === "sysmon"
                    onClicked: ShellState.toggle("sysmon")

                    GridLayout {
                        id: sysLayout
                        anchors.centerIn: parent
                        columns: Theme.barVertical ? 1 : 999
                        rowSpacing: Theme.barVertical ? Theme.px(1) : 0
                        columnSpacing: Theme.spacingXs

                        MdIcon {
                            Layout.alignment: Qt.AlignCenter
                            codepoint: Icons.chip
                            font.pixelSize: Math.min(Theme.iconPx(14), Theme.barIconSize)
                            color: Theme.accent
                        }
                        StyledText {
                            Layout.alignment: Qt.AlignCenter
                            Layout.preferredWidth: Theme.barVertical ? sysButton.verticalTextWidth : -1
                            horizontalAlignment: Text.AlignHCenter
                            fontSizeMode: Theme.barVertical ? Text.HorizontalFit : Text.FixedSize
                            minimumPixelSize: Theme.px(7)
                            elide: Text.ElideNone
                            text: Math.round(SysStats.cpu * 100) + "%"
                            font.pixelSize: Theme.barVertical ? sysButton.verticalTextSize : Theme.fontSmall
                        }
                        MdIcon {
                            Layout.alignment: Qt.AlignCenter
                            Layout.leftMargin: Theme.barVertical ? 0 : Theme.spacingXs
                            Layout.topMargin: Theme.barVertical ? Theme.spacingXs : 0
                            codepoint: Icons.memory
                            font.pixelSize: Math.min(Theme.iconPx(14), Theme.barIconSize)
                            color: Theme.accent
                        }
                        StyledText {
                            Layout.alignment: Qt.AlignCenter
                            Layout.preferredWidth: Theme.barVertical ? sysButton.verticalTextWidth : -1
                            horizontalAlignment: Text.AlignHCenter
                            fontSizeMode: Theme.barVertical ? Text.HorizontalFit : Text.FixedSize
                            minimumPixelSize: Theme.px(7)
                            elide: Text.ElideNone
                            text: Math.round(SysStats.mem * 100) + "%"
                            font.pixelSize: Theme.barVertical ? sysButton.verticalTextSize : Theme.fontSmall
                        }
                    }
                }

                Island {
                    Layout.alignment: Qt.AlignCenter
                    framed: true
                    spacing: Theme.spacingXs

                    Button {
                        id: trayToggle
                        Layout.alignment: Qt.AlignCenter
                        visible: SystemTray.items.values.length > 0
                        implicitWidth: Theme.barTrayItemHeight
                        implicitHeight: Theme.barTrayItemHeight
                        active: ShellState.panel === "tray"
                        activeFocusOnTab: true
                        framed: activeFocus
                        Accessible.name: active ? qsTr("Hide tray apps") : qsTr("Show tray apps")
                        onClicked: {
                            ShellState.trayScreen = bar.screen;
                            var center = trayToggle.mapToItem(bar.contentItem, width / 2, height / 2);
                            ShellState.trayAnchorX = center.x;
                            ShellState.trayAnchorY = center.y;
                            ShellState.toggle("tray");
                        }

                        MdIcon {
                            anchors.centerIn: parent
                            codepoint: {
                                if (Theme.barPosition === "bottom")
                                    return trayToggle.active ? Icons.chevronDown : Icons.chevronUp;
                                if (Theme.barPosition === "left")
                                    return trayToggle.active ? Icons.chevronLeft : Icons.chevronRight;
                                if (Theme.barPosition === "right")
                                    return trayToggle.active ? Icons.chevronRight : Icons.chevronLeft;
                                return trayToggle.active ? Icons.chevronUp : Icons.chevronDown;
                            }
                            font.pixelSize: Theme.barIconSize
                        }
                    }

                    PrivacyIndicators {}
                    CapsLockIndicator {}

                    // Keyboard layout (with more than one); click for the next.
                    Button {
                        Layout.alignment: Qt.AlignCenter
                        visible: KeyboardLayout.several
                        implicitWidth: Theme.barVertical ? Theme.barTrayItemHeight : layoutCode.implicitWidth + Theme.spacingS * 2
                        implicitHeight: Theme.barVertical ? Math.max(Theme.barTrayItemHeight, layoutCode.implicitHeight + Theme.spacingXs * 2) : Theme.barTrayItemHeight
                        onClicked: KeyboardLayout.next()

                        LayoutCode {
                            id: layoutCode
                            anchors.centerIn: parent
                            maxWidth: Theme.barVertical ? Math.max(Theme.px(14), Theme.barTrayItemHeight - Theme.px(2)) : 0
                        }
                    }

                    BarSystemStatus {
                        sink: root.sink
                    }

                    // Notification center (bell + unread badge)
                    Button {
                        Layout.alignment: Qt.AlignCenter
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

                // Clock: time over date, scaled to fit compact horizontal bars and stacked for vertical bars.
                Button {
                    id: clockButton
                    objectName: "barClock"
                    readonly property var verticalTime: Theme.barVertical ? ClockFormat.timeParts(ClockFormat.now) : ({ primary: "", secondary: "", suffix: "" })
                    readonly property int verticalTextWidth: Math.max(Theme.px(16), Theme.barTrayHeight - Theme.px(4))
                    readonly property int verticalTimeSize: Math.min(Theme.fontBody, Math.max(Theme.px(9), Math.round(Theme.barTrayHeight * 0.44)))
                    readonly property int timeSize: Math.min(Theme.fontBody, Math.max(Theme.px(9), Math.round(Theme.barTrayHeight * 0.42)))
                    readonly property int dateSize: Math.min(Theme.fontSmall, Math.max(Theme.px(8), Math.round(Theme.barTrayHeight * 0.36)))
                    Layout.alignment: Qt.AlignCenter
                    implicitWidth: Theme.barVertical ? Theme.barTrayHeight : clockColumn.implicitWidth + Theme.spacingS * 2
                    implicitHeight: Theme.barVertical ? clockColumn.implicitHeight + Theme.spacingXs * 2 : Theme.barTrayHeight
                    active: ShellState.panel === "calendar"
                    onClicked: ShellState.toggle("calendar")

                    Column {
                        id: clockColumn
                        anchors.centerIn: parent
                        spacing: Theme.barVertical ? Theme.px(-2) : (Theme.barHeight < Theme.px(38) ? Theme.px(-4) : Theme.px(-2))

                        StyledText {
                            id: clockTime
                            objectName: "barClockTime"
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Theme.barVertical ? clockButton.verticalTextWidth : implicitWidth
                            horizontalAlignment: Text.AlignHCenter
                            fontSizeMode: Theme.barVertical ? Text.HorizontalFit : Text.FixedSize
                            minimumPixelSize: Theme.px(7)
                            elide: Text.ElideNone
                            text: Theme.barVertical ? clockButton.verticalTime.primary : ClockFormat.time(ClockFormat.now)
                            font.pixelSize: Theme.barVertical ? clockButton.verticalTimeSize : clockButton.timeSize
                            font.weight: Theme.barVertical ? Font.DemiBold : Font.Normal
                        }
                        StyledText {
                            id: clockMinutes
                            objectName: "barClockMinutes"
                            visible: Theme.barVertical && clockButton.verticalTime.secondary !== ""
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: clockButton.verticalTextWidth
                            horizontalAlignment: Text.AlignHCenter
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: Theme.px(7)
                            elide: Text.ElideNone
                            text: clockButton.verticalTime.secondary
                            font.pixelSize: clockButton.verticalTimeSize
                        }
                        StyledText {
                            id: clockMeridiem
                            visible: Theme.barVertical && clockButton.verticalTime.suffix !== ""
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: clockButton.verticalTextWidth
                            horizontalAlignment: Text.AlignHCenter
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: Theme.px(6)
                            elide: Text.ElideNone
                            text: clockButton.verticalTime.suffix
                            font.pixelSize: Math.min(Theme.fontSmall, Math.max(Theme.px(7), Math.round(Theme.barTrayHeight * 0.3)))
                            color: Theme.textSurfaceVariant
                        }
                        StyledText {
                            id: clockDate
                            objectName: "barClockDate"
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Theme.barVertical ? clockButton.verticalTextWidth : implicitWidth
                            horizontalAlignment: Text.AlignHCenter
                            fontSizeMode: Theme.barVertical ? Text.HorizontalFit : Text.FixedSize
                            minimumPixelSize: Theme.px(7)
                            elide: Text.ElideNone
                            topPadding: Theme.barVertical ? Theme.px(2) : 0
                            text: Theme.barVertical ? ClockFormat.compactDate(ClockFormat.now) : ClockFormat.date(ClockFormat.now, false)
                            font.pixelSize: clockButton.dateSize
                            color: Theme.barVertical ? Theme.textSurfaceVariant : Theme.textSurface
                        }
                    }
                }
            }
        }
    }

    // -- Background objects -------------------------------------------------
    Connections {
        target: Theme
        function onBarPositionChanged() {
            ShellState.trayAnchorX = -1;
            ShellState.trayAnchorY = -1;
        }
    }

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }
}
