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

    implicitWidth: systemRow.implicitWidth + Theme.spacingS * 2
    implicitHeight: Theme.barTrayItemHeight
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

    RowLayout {
        id: systemRow
        anchors.centerIn: parent
        spacing: Theme.spacingXs

        MdIcon {
            objectName: "networkStatus"
            codepoint: systemButton.networkIcon
            font.pixelSize: Theme.barIconSize
            color: systemButton.netDevice ? Theme.textSurface : Theme.outline
        }

        // Battery: icon only, plus the percentage when low or charging.
        RowLayout {
            id: battery
            readonly property var device: UPower.displayDevice
            readonly property bool charging: device.state === UPowerDeviceState.Charging || device.state === UPowerDeviceState.FullyCharged
            readonly property bool low: device.percentage <= 15 && device.state === UPowerDeviceState.Discharging
            visible: device.ready && device.isLaptopBattery
            spacing: Theme.px(2)

            MdIcon {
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
                visible: battery.low || battery.device.state === UPowerDeviceState.Charging
                text: Math.round(battery.device.percentage) + "%"
                font.pixelSize: Theme.fontSmall
                color: battery.low ? Theme.textBarError : Theme.textSurface
            }
        }

        Item {
            id: speakerStatus
            objectName: "speakerStatus"
            implicitWidth: Theme.px(22)
            implicitHeight: systemButton.implicitHeight

            MdIcon {
                anchors.centerIn: parent
                codepoint: systemButton.volumeIcon
                font.pixelSize: Theme.barIconSize
                color: systemButton.sink?.audio?.muted ? Theme.outline : Theme.textSurface
            }
        }
    }
}
