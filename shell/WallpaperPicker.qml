import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

Scope {
    id: root

    // -- State --------------------------------------------------------------
    property var files: []
    readonly property alias windows: panels.instances

    // -- Helper functions ---------------------------------------------------
    function refresh() {
        listing.running = true;
    }

    function select(wallpaperPath) {
        Wallpaper.localPath = wallpaperPath;
        Settings.reset("bingWallpaper");
        store.setText(wallpaperPath + "\n");
        ShellState.close();
    }

    // -- Visual tree --------------------------------------------------------
    Variants {
        id: panels
        model: Quickshell.screens

        PanelWindow {
            id: window

            required property var modelData
            readonly property bool focusedHere: ShellState.panel === "wallpaper" && ShellState.isFocusedScreen(modelData)

            screen: modelData
            visible: focusedHere || card.animating
            color: "transparent"
            aboveWindows: true
            exclusionMode: ExclusionMode.Ignore

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            WlrLayershell.namespace: "shell-panel"
            WlrLayershell.keyboardFocus: focusedHere ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            onFocusedHereChanged: {
                if (focusedHere)
                    (Wallpaper.bingEnabled ? bingSwitch : grid).forceActiveFocus();
            }

            Rectangle {
                anchors.fill: parent
                color: Theme.scrim
                opacity: card.shown ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.durMedium } }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: ShellState.close()
            }

            PanelCard {
                id: card
                shown: window.focusedHere
                width: Math.min(window.width - 80, 1000)
                height: Math.min(window.height - 140, 640)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingXl
                    spacing: Theme.spacingL

                    RowLayout {
                        spacing: Theme.spacingM

                        Rectangle {
                            implicitWidth: Theme.px(40)
                            implicitHeight: Theme.px(40)
                            radius: Theme.radiusFull
                            color: Theme.primaryContainer

                            MdIcon {
                                anchors.centerIn: parent
                                codepoint: 0xF02E9
                                color: Theme.textPrimaryContainer
                                font.pixelSize: Theme.iconPx(20)
                            }
                        }

                        ColumnLayout {
                            spacing: 0
                            StyledText {
                                text: qsTr("Wallpapers")
                                font.pixelSize: Theme.fontHeadline
                                font.weight: Font.Bold
                            }
                            StyledText {
                                text: (root.files.length === 1 ? qsTr("%1 local image") : qsTr("%1 local images")).arg(root.files.length)
                                font.pixelSize: Theme.fontSmall
                                color: Theme.textSurfaceVariant
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: Theme.px(6)
                        Layout.rightMargin: Theme.px(6)
                        spacing: Theme.spacingM

                        Image {
                            visible: Wallpaper.bingEnabled && Wallpaper.bingPath !== ""
                            Layout.preferredWidth: Theme.px(72)
                            Layout.preferredHeight: Theme.px(42)
                            clip: true
                            source: visible ? Theme.fileUrl(Wallpaper.bingPath) : ""
                            sourceSize.width: 180
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            StyledText {
                                id: bingLabel
                                Layout.fillWidth: true
                                text: qsTr("Bing wallpaper of the day")
                                font.weight: Font.DemiBold
                            }
                            StyledText {
                                Layout.fillWidth: true
                                font.pixelSize: Theme.fontSmall
                                color: Theme.textSurfaceVariant
                                text: {
                                    if (!Wallpaper.bingEnabled)
                                        return qsTr("Automatically match your display and update at midnight");
                                    if (Wallpaper.retryPending)
                                        return qsTr("Today's image is unavailable. Will retry automatically.");
                                    if (Wallpaper.downloading || !Wallpaper.bingPath)
                                        return qsTr("Downloading today's image…");
                                    return qsTr("%1 · Updates at midnight").arg(Wallpaper.bingResolution);
                                }
                            }
                        }

                        Switch {
                            id: bingSwitch
                            checked: Wallpaper.bingEnabled
                            Accessible.role: Accessible.CheckBox
                            Accessible.name: bingLabel.text
                            Accessible.checked: checked
                            Accessible.onToggleAction: toggled()
                            Keys.onReturnPressed: toggled()
                            Keys.onEscapePressed: ShellState.close()
                            KeyNavigation.down: grid
                            onToggled: Settings.set("bingWallpaper", !checked)

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: -Theme.spacingXs
                                visible: bingSwitch.activeFocus
                                color: "transparent"
                                radius: Theme.radiusFull
                                border.color: Theme.primaryIndicator
                            }
                        }
                    }

                    GridView {
                        id: grid
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        focus: true
                        boundsBehavior: Flickable.StopAtBounds
                        cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 236)))
                        cellHeight: Theme.px(156)
                        model: root.files
                        keyNavigationEnabled: true
                        Keys.onEscapePressed: ShellState.close()
                        Keys.onReturnPressed: if (currentIndex >= 0) root.select(root.files[currentIndex])

                        delegate: Item {
                            id: tile
                            required property int index
                            required property string modelData
                            readonly property bool selected: !Wallpaper.bingEnabled && modelData === Wallpaper.path
                            readonly property bool hot: hover.containsMouse || GridView.isCurrentItem && grid.activeFocus

                            width: grid.cellWidth
                            height: grid.cellHeight

                            ClippingRectangle {
                                anchors.fill: parent
                                anchors.margins: Theme.px(6)
                                radius: tile.selected ? Theme.radiusLarge : Theme.radius
                                color: Theme.surfaceContainerHigh
                                border.width: {
                                    if (tile.selected)
                                        return 3;
                                    if (tile.hot)
                                        return 2;
                                    return 0;
                                }
                                border.color: tile.selected ? Theme.primaryIndicator : Theme.outline
                                scale: tile.hot ? 1.03 : 1

                                Behavior on scale { NumberAnimation { duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.emphasized } }
                                Behavior on radius { NumberAnimation { duration: Theme.durMedium } }

                                Image {
                                    anchors.fill: parent
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    sourceSize.width: 440
                                    sourceSize.height: 260
                                    source: Theme.fileUrl(tile.modelData)
                                    opacity: status === Image.Ready ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: Theme.durMedium } }
                                }

                                Rectangle {
                                    visible: tile.selected
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: Theme.spacingS
                                    width: Theme.px(26)
                                    height: Theme.px(26)
                                    radius: Theme.radiusFull
                                    color: Theme.primary

                                    MdIcon {
                                        anchors.centerIn: parent
                                        codepoint: 0xF012C // md-check
                                        color: Theme.textPrimary
                                        font.pixelSize: Theme.iconPx(14)
                                    }
                                }
                            }

                            MouseArea {
                                id: hover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.select(tile.modelData)
                            }
                        }
                    }
                }
            }
        }
    }

    // -- Background objects -------------------------------------------------
    FileView {
        id: store
        path: Quickshell.statePath("wallpaper")
        printErrors: false
        onLoaded: {
            var savedPath = text().trim();
            if (savedPath !== "")
                Wallpaper.localPath = savedPath;
        }
    }

    Process {
        id: listing
        command: ["ls", "-1", Wallpaper.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                var trimmed = text.trim();
                var fileNames = trimmed === "" ? [] : trimmed.split("\n");
                var imagePaths = [];
                for (var i = 0; i < fileNames.length; i++) {
                    if (/\.(png|jpe?g|webp)$/i.test(fileNames[i]))
                        imagePaths.push(Wallpaper.dir + "/" + fileNames[i]);
                }
                imagePaths.sort();
                root.files = imagePaths;
            }
        }
    }

    Connections {
        target: ShellState
        function onPanelChanged() {
            if (ShellState.panel === "wallpaper")
                root.refresh();
        }
    }
}
