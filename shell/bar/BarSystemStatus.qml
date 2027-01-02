import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import Quickshell.Services.UPower
import qs

// Shared Quick Settings bar button: network icon, battery, and speaker with
// scroll-wheel volume control over the speaker glyph.
Button {
    id: systemButton

    required property var sink

    // Connected network device (wifi preferred for the signal icon).
    readonly property var netDevice: {
        var devices = Networking.devices.values;
        var fallbackWired = null;
        for (var i = 0; i < devices.length; i++) {
            var device = devices[i];
            if (!device.connected)
                continue;
            if (device.type === DeviceType.Wired && fallbackWired === null)
                fallbackWired = device;
            else if (device.type === DeviceType.Wifi)
                return device;
        }
        return fallbackWired;
    }

    readonly property var wifiNetwork: {
        if (!netDevice || netDevice.type !== DeviceType.Wifi)
            return null;
        var networks = netDevice.networks.values;
        for (var i = 0; i < networks.length; i++) {
            if (networks[i].connected)
                return networks[i];
        }
        return null;
    }

    readonly property int volumeIcon: ShellState.sinkGlyph(sink)
    readonly property int networkIcon: {
        if (!netDevice)
            return Icons.wifiOff;
        if (netDevice.type === DeviceType.Wired)
            return Icons.ethernet;
        return ShellState.wifiGlyph(wifiNetwork ? wifiNetwork.signalStrength : 1);
    }

    Layout.alignment: Qt.AlignCenter
    implicitWidth: Theme.barVertical ? Theme.barTrayItemHeight : systemLayout.implicitWidth + Theme.spacingS * 2
    implicitHeight: Theme.barVertical ? systemLayout.implicitHeight + Theme.spacingXs * 2 : Theme.barTrayItemHeight
    active: ShellState.panel === "quicksettings"
    passWheel: true
    activeFocusOnTab: true
    framed: activeFocus
    Accessible.name: qsTr("Quick settings")
    onClicked: ShellState.toggle("quicksettings")
    onWheel: wheel => {
        var pos = speakerStatus.mapFromItem(systemButton, wheel.x, wheel.y);
        if (!speakerStatus.contains(pos) || wheel.angleDelta.y === 0)
            return;
        var audio = systemButton.sink?.ready ? systemButton.sink.audio : null;
        if (!audio)
            return;
        wheel.accepted = true;
        if (wheel.angleDelta.y < 0)
            audio.volume = Math.max(0, audio.volume - 0.05);
        else if (audio.volume < 1.5)
            audio.volume = Math.min(1.5, audio.volume + 0.05);
    }

    GridLayout {
        id: systemLayout
        anchors.centerIn: parent
        columns: Theme.barVertical ? 1 : 999
        rowSpacing: Theme.spacingXs
        columnSpacing: Theme.spacingXs

        MdIcon {
            objectName: "networkStatus"
            Layout.alignment: Qt.AlignCenter
            codepoint: systemButton.networkIcon
            font.pixelSize: Theme.barIconSize
            color: systemButton.netDevice ? Theme.textSurface : Theme.outline
        }

        // Battery: icon only, plus the percentage when low or charging.
        GridLayout {
            id: battery
            readonly property var device: UPower.displayDevice
            readonly property bool charging: device.state === UPowerDeviceState.Charging || device.state === UPowerDeviceState.FullyCharged
            readonly property bool low: device.percentage <= 15 && device.state === UPowerDeviceState.Discharging
            Layout.alignment: Qt.AlignCenter
            visible: device.ready && device.isLaptopBattery
            columns: Theme.barVertical ? 1 : 999
            rowSpacing: Theme.px(1)
            columnSpacing: Theme.px(2)

            MdIcon {
                Layout.alignment: Qt.AlignCenter
                codepoint: battery.charging ? Icons.batteryCharging : ShellState.batteryGlyph(battery.device.percentage / 100)
                font.pixelSize: Theme.barIconSize
                color: {
                    if (battery.low)
                        return Theme.textBarError;
                    if (battery.charging)
                        return Theme.success;
                    return Theme.textSurface;
                }
            }
            StyledText {
                Layout.alignment: Qt.AlignCenter
                Layout.preferredWidth: Theme.barVertical ? Math.max(Theme.px(14), Theme.barTrayItemHeight - Theme.px(2)) : -1
                visible: battery.low || battery.device.state === UPowerDeviceState.Charging
                horizontalAlignment: Text.AlignHCenter
                fontSizeMode: Theme.barVertical ? Text.HorizontalFit : Text.FixedSize
                minimumPixelSize: Theme.px(7)
                elide: Text.ElideNone
                text: Math.round(battery.device.percentage) + "%"
                font.pixelSize: Theme.barVertical ? Math.min(Theme.fontSmall, Math.max(Theme.px(8), Math.round(Theme.barTrayItemHeight * 0.38))) : Theme.fontSmall
                color: battery.low ? Theme.textBarError : Theme.textSurface
            }
        }

        Item {
            id: speakerStatus
            objectName: "speakerStatus"
            Layout.alignment: Qt.AlignCenter
            implicitWidth: Theme.barVertical ? Theme.barTrayItemHeight : Theme.px(22)
            implicitHeight: Theme.barVertical ? Theme.px(22) : Theme.barTrayItemHeight

            MdIcon {
                anchors.centerIn: parent
                codepoint: systemButton.volumeIcon
                font.pixelSize: Theme.barIconSize
                color: systemButton.sink?.audio?.muted ? Theme.outline : Theme.textSurface
            }
        }
    }
}
