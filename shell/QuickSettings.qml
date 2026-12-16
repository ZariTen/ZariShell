import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.Pipewire

// Quick settings: keyboard layout (with more than one), Wi-Fi and Bluetooth
// (tiles open their pickers), sound, DND, brightness, power.
Scope {
    id: root

    // -- State and derived properties ---------------------------------------
    readonly property bool open: ShellState.panel === "quicksettings"
    readonly property alias window: panel
    readonly property string page: ShellState.quickSettingsPage
    property bool hasBacklight: false
    property real brightness: 0
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var btConnected: adapter ? adapter.devices.values.filter(device => device.connected) : []
    readonly property var sink: Pipewire.defaultAudioSink

    // -- Helper functions ---------------------------------------------------
    function wifiTileShowsEthernet() {
        return wifi.wired !== "" && wifi.activeSsid === "" && wifi.connecting === "";
    }

    function wifiTileIcon() {
        if (wifiTileShowsEthernet())
            return 0xF0200; // md-ethernet
        if (!wifi.radioOn)
            return 0xF05AA; // md-wifi_off
        if (wifi.activeSsid !== "")
            return ShellState.wifiGlyph(wifi.activeSignal / 100);
        return 0xF05A9; // md-wifi
    }

    function wifiTileLabel() {
        return wifiTileShowsEthernet() ? qsTr("Ethernet") : qsTr("Wi-Fi");
    }

    function wifiTileSublabel() {
        if (wifi.connecting !== "")
            return qsTr("Connecting to %1\u2026").arg(wifi.connecting);
        if (wifi.activeSsid !== "")
            return wifi.activeSsid;
        if (wifiTileShowsEthernet())
            return qsTr("Connected");
        if (wifi.radioOn)
            return qsTr("Not connected");
        return qsTr("Off");
    }

    function refresh() {
        wifi.refresh(false);
        backlightQuery.running = true;
        KeyboardLayout.refresh();
    }

    onOpenChanged: if (open) refresh()

    // -- Visual tree --------------------------------------------------------
    DropPanel {
        id: panel
        name: "quicksettings"
        align: "right"
        cardWidth: Theme.widthPx(380)
        canGoBack: root.page !== "main"
        onBack: ShellState.quickSettingsPage = "main"

        ColumnLayout {
            id: mainPage
            Layout.fillWidth: true
            spacing: Theme.spacingM
            visible: root.page === "main"
            onVisibleChanged: if (visible) mainFade.restart()

            NumberAnimation {
                id: mainFade
                target: mainPage
                property: "opacity"
                from: 0
                to: 1
                duration: Theme.durMedium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.standard
            }

            PanelHeader {
                codepoint: 0xF0493 // md-cog
                title: qsTr("Quick settings")

                // Active keyboard layout; click for the next one.
                Button {
                    visible: KeyboardLayout.several
                    framed: true
                    implicitWidth: layoutRow.implicitWidth + Theme.spacingS * 2
                    implicitHeight: Theme.px(28)
                    onClicked: KeyboardLayout.next()

                    Row {
                        id: layoutRow
                        anchors.centerIn: parent
                        spacing: Theme.spacingXs

                        MdIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            codepoint: 0xF030C // md-keyboard
                        }
                        LayoutCode {
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
                IconButton {
                    codepoint: 0xF062E // md-tune
                    onClicked: ShellState.toggle("settings")
                }
                IconButton {
                    codepoint: 0xF0425 // md-power
                    icon.color: Theme.error
                    onClicked: ShellState.toggle("power")
                }
            }

            OutputVolume {
                sink: root.sink
                showDetails: true
                onDetails: ShellState.quickSettingsPage = "sound"
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                uniformCellWidths: true
                rowSpacing: Theme.spacingS
                columnSpacing: Theme.spacingS

                // Tile body toggles the radio; the chevron opens the picker.
                // When wired, the tile reports Ethernet and opens the picker.
                ExpandTile {
                    codepoint: root.wifiTileIcon()
                    label: root.wifiTileLabel()
                    sublabel: root.wifiTileSublabel()
                    active: wifi.radioOn || root.wifiTileShowsEthernet()
                    onClicked: root.wifiTileShowsEthernet() ? ShellState.quickSettingsPage = "wifi" : wifi.setRadio()
                    onExpand: ShellState.quickSettingsPage = "wifi"
                }

                ExpandTile {
                    codepoint: root.adapter && root.adapter.enabled ? 0xF00AF : 0xF00B2 // md-bluetooth / md-bluetooth_off
                    label: qsTr("Bluetooth")
                    sublabel: {
                        if (!root.adapter)
                            return qsTr("No adapter");
                        if (!root.adapter.enabled)
                            return qsTr("Off");
                        if (root.btConnected.length > 0)
                            return root.btConnected.map(device => device.name).join(", ");
                        return qsTr("On");
                    }
                    active: root.adapter !== null && root.adapter.enabled
                    enabled: root.adapter !== null
                    onClicked: root.adapter.enabled = !root.adapter.enabled
                    onExpand: ShellState.quickSettingsPage = "bluetooth"
                }

                Tile {
                    codepoint: Notifs.dnd ? 0xF009B : 0xF009A
                    label: qsTr("Do not disturb")
                    sublabel: Notifs.dnd ? qsTr("Toasts hidden") : qsTr("Off")
                    active: Notifs.dnd
                    onClicked: Notifs.dnd = !Notifs.dnd
                }

                Tile {
                    codepoint: 0xF0425
                    label: qsTr("Power")
                    sublabel: qsTr("Lock, sleep, restart\u2026")
                    onClicked: ShellState.toggle("power")
                }
            }


            // Brightness (only with a backlight device)
            RowLayout {
                Layout.fillWidth: true
                visible: root.hasBacklight
                spacing: Theme.spacingS

                MdIcon {
                    Layout.preferredWidth: Theme.px(28)
                    codepoint: 0xF00DF
                }
                Slider {
                    Layout.fillWidth: true
                    value: root.brightness
                    onMoved: ratio => {
                        root.brightness = ratio;
                        backlightSet.command = ["brightnessctl", "-c", "backlight", "set", Math.max(1, Math.round(ratio * 100)) + "%"];
                        backlightSet.running = true;
                    }
                }
                StyledText {
                    Layout.preferredWidth: Theme.px(40)
                    horizontalAlignment: Text.AlignRight
                    text: Math.round(root.brightness * 100) + "%"
                    font.pixelSize: Theme.fontSmall
                    color: Theme.textSurfaceVariant
                }
            }
        }

        WifiPage {
            id: wifi
            shown: root.open && root.page === "wifi"
            onBack: ShellState.quickSettingsPage = "main"
        }

        BluetoothPage {
            shown: root.open && root.page === "bluetooth"
            onBack: ShellState.quickSettingsPage = "main"
        }

        SoundPage {
            shown: root.open && root.page === "sound"
            onBack: ShellState.quickSettingsPage = "main"
        }
    }

    // -- Background objects -------------------------------------------------
    PwObjectTracker {
        objects: root.open && root.page === "main" && root.sink ? [root.sink] : []
    }

    // brightnessctl -m: device,class,current,percent%,max
    Process {
        id: backlightQuery
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                var match = /,(\d+)%,/.exec(text);
                root.hasBacklight = match !== null;
                if (match)
                    root.brightness = Number(match[1]) / 100;
            }
        }
    }

    Process {
        id: backlightSet
    }
}
