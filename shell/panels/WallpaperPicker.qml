import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs

// Modal wallpaper picker with Bing Wallpaper of the Day toggle and local image grid.
Scope {
    id: root

    // -- State --------------------------------------------------------------
    property var files: []
    property bool mounted: ShellState.panel === "wallpaper"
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
        model: root.mounted ? Quickshell.screens : []

        ModalLayer {
            id: window

            required property var modelData
            readonly property bool focusedHere: ShellState.panel === "wallpaper" && ShellState.isFocusedScreen(modelData)

            screen: modelData
            active: focusedHere
            keepVisible: card.animating
            scrimVisible: true

            onFocusedHereChanged: {
                if (focusedHere)
                    (Wallpaper.bingEnabled ? bingSwitch : grid).forceActiveFocus();
            }
            Component.onCompleted: {
                if (focusedHere)
                    (Wallpaper.bingEnabled ? bingSwitch : grid).forceActiveFocus();
            }

            PanelCard {
                id: card
                shown: window.focusedHere
                width: Math.min(window.width - Theme.barInsetLeft - Theme.barInsetRight - 80, 1000)
                height: Math.min(window.height - Theme.barInsetTop - Theme.barInsetBottom - 140, 640)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingXl
                    spacing: Theme.spacingL

                    PanelHeader {
                        prominent: true
                        codepoint: Icons.image
                        title: qsTr("Wallpapers")
                        subtitle: (root.files.length === 1 ? qsTr("%1 local image") : qsTr("%1 local images")).arg(root.files.length)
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
                                        return qsTr("Download in UHD and update at midnight");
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
                            Accessible.name: bingLabel.text
                            Keys.onEscapePressed: ShellState.close()
                            KeyNavigation.down: grid
                            onToggled: Settings.set("bingWallpaper", !checked)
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
                                        codepoint: Icons.check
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

    Timer {
        id: unloadTimer
        interval: Theme.durLong + 150
        onTriggered: {
            if (ShellState.panel !== "wallpaper") {
                root.mounted = false;
                root.files = [];
            }
        }
    }

    Connections {
        target: ShellState
        function onPanelChanged() {
            if (ShellState.panel === "wallpaper") {
                unloadTimer.stop();
                root.mounted = true;
                root.refresh();
            } else if (root.mounted) {
                unloadTimer.restart();
            }
        }
    }
}
