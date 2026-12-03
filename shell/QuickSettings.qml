import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.Pipewire

// Quick settings: keyboard layout (with more than one), Wi-Fi and Bluetooth
// (tiles open their pickers), DND, sound, brightness, power.
Scope {
    id: root

    // -- State and derived properties ---------------------------------------
    readonly property bool open: ShellState.panel === "quicksettings"
    readonly property alias window: panel
    property string page: "main"   // "main" | "wifi" | "bluetooth" | "sound" | "about"
    property bool hasBacklight: false
    property real brightness: 0
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinkAudio: sink && sink.ready ? sink.audio : null
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var btConnected: adapter ? adapter.devices.values.filter(device => device.connected) : []

    // -- Helper functions ---------------------------------------------------
    function refresh() {
        wifi.refresh(false);
        backlightQuery.running = true;
        KeyboardLayout.refresh();
    }

    function goBack() {
        var previousPage = page;
        page = "main";
        if (previousPage === "about")
            aboutButton.forceActiveFocus();
    }

    onOpenChanged: if (open) {
        page = "main";
        refresh();
    }

    // -- Visual tree --------------------------------------------------------
    DropPanel {
        id: panel
        name: "quicksettings"
        align: "right"
        cardWidth: Theme.widthPx(380)
        canGoBack: root.page !== "main"
        onBack: root.goBack()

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

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                uniformCellWidths: true
                rowSpacing: Theme.spacingS
                columnSpacing: Theme.spacingS

                // Tile body toggles the radio; the chevron opens the picker.
                ExpandTile {
                    codepoint: {
                        if (!wifi.radioOn)
                            return 0xF05AA;
                        if (wifi.activeSsid !== "")
                            return ShellState.wifiGlyph(wifi.activeSignal / 100);

                        return 0xF05A9;
                    }
                    label: qsTr("Wi-Fi")
                    sublabel: {
                        if (wifi.connecting !== "")
                            return qsTr("Connecting to %1\u2026").arg(wifi.connecting);
                        if (wifi.radioOn)
                            return wifi.activeSsid || qsTr("Not connected");
                        return wifi.wired !== "" ? qsTr("Off \u00b7 wired: %1").arg(wifi.wired) : qsTr("Off");
                    }
                    active: wifi.radioOn
                    onClicked: wifi.setRadio()
                    onExpand: root.page = "wifi"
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
                    onExpand: root.page = "bluetooth"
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

            // System volume and the Sound picker (also available without an output).
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingS

                IconButton {
                    visible: !!root.sinkAudio
                    codepoint: ShellState.sinkGlyph(root.sink)
                    onClicked: if (root.sinkAudio) root.sinkAudio.muted = !root.sinkAudio.muted
                }
                Slider {
                    visible: !!root.sinkAudio
                    Layout.fillWidth: true
                    value: root.sinkAudio && !root.sinkAudio.muted ? Math.min(1, root.sinkAudio.volume) : 0
                    onMoved: ratio => {
                        var audio = root.sinkAudio;
                        if (!audio)
                            return;
                        audio.muted = false;
                        audio.volume = ratio;
                    }
                }
                StyledText {
                    visible: !!root.sinkAudio
                    Layout.preferredWidth: Theme.px(40)
                    horizontalAlignment: Text.AlignRight
                    text: root.sinkAudio ? (root.sinkAudio.muted ? qsTr("Muted") : Math.round(root.sinkAudio.volume * 100) + "%") : ""
                    font.pixelSize: Theme.fontSmall
                    color: Theme.textSurfaceVariant
                }
                Item {
                    visible: !root.sinkAudio
                    Layout.fillWidth: true
                }
                ActionButton {
                    id: soundButton
                    text: qsTr("Sound")
                    activeFocusOnTab: true
                    active: activeFocus
                    Accessible.role: Accessible.Button
                    Accessible.name: text
                    Accessible.onPressAction: root.page = "sound"
                    Keys.onReturnPressed: root.page = "sound"
                    Keys.onSpacePressed: root.page = "sound"
                    onClicked: root.page = "sound"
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

            ActionButton {
                id: aboutButton
                Layout.alignment: Qt.AlignRight
                text: qsTr("About")
                activeFocusOnTab: true
                active: activeFocus
                Accessible.role: Accessible.Button
                Accessible.name: text
                Accessible.onPressAction: clicked(null)
                Keys.onReturnPressed: clicked(null)
                Keys.onSpacePressed: clicked(null)
                onClicked: root.page = "about"
            }
        }

        WifiPage {
            id: wifi
            shown: root.open && root.page === "wifi"
            onBack: root.page = "main"
        }

        BluetoothPage {
            shown: root.open && root.page === "bluetooth"
            onBack: root.page = "main"
        }

        SoundPage {
            shown: root.open && root.page === "sound"
            onBack: {
                root.page = "main";
                soundButton.forceActiveFocus();
            }
        }

        AboutPage {
            shown: root.open && root.page === "about"
            onBack: root.goBack()
        }
    }

    // -- Background objects -------------------------------------------------
    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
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
