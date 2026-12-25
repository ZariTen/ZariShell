import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs

// Quick Settings Sound page: output/input device pickers and output/microphone volume controls.
QsPage {
    id: page

    readonly property var devices: Pipewire.nodes.values.filter(node => !node.isStream && node.audio)
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var micAudio: source && source.ready ? source.audio : null

    codepoint: Icons.volumeHigh
    title: qsTr("Sound")
    onShownChanged: if (shown) {
        if (outputs.visible)
            outputs.forceActiveFocus();
        else if (inputs.visible)
            inputs.forceActiveFocus();
    }
    Component.onCompleted: if (shown) {
        if (outputs.visible)
            outputs.forceActiveFocus();
        else if (inputs.visible)
            inputs.forceActiveFocus();
    }

    component DeviceList: QsList {
        id: list

        required property var devices
        required property var activeDevice
        required property int glyph
        signal selected(var device)

        activeFocusOnTab: true
        Layout.preferredHeight: Math.min(contentHeight, Theme.px(144))
        visible: count > 0
        model: ScriptModel {
            values: list.devices
            objectProp: "id"
        }
        onActivated: row => select(row.modelData)

        function select(device) {
            if (Pipewire.ready && device && list.devices.includes(device))
                selected(device);
        }

        delegate: QsRow {
            id: entry

            required property var modelData
            required property int index

            width: ListView.view.width
            codepoint: list.glyph
            title: modelData.description || modelData.nickname || modelData.name
            subtitle: highlighted ? qsTr("Default") : ""
            highlighted: modelData === list.activeDevice
            current: list.keyActive && list.activeFocus && list.cursor === index
            onClicked: {
                list.cursor = index;
                list.select(modelData);
            }
            onHoveredChanged: if (hovered) {
                list.keyActive = false;
                list.cursor = index;
            }
        }
    }

    StyledText {
        Layout.fillWidth: true
        text: qsTr("Sound output")
        font.weight: Font.DemiBold
    }

    OutputVolume {
        sink: page.sink
    }

    StyledText {
        Layout.fillWidth: true
        visible: !outputs.visible
        text: qsTr("No sound outputs available")
        color: Theme.textSurfaceVariant
    }

    DeviceList {
        id: outputs
        devices: page.devices.filter(node => node.isSink)
        activeDevice: page.sink
        glyph: Icons.speaker
        onSelected: device => Pipewire.preferredDefaultAudioSink = device
    }

    StyledText {
        Layout.fillWidth: true
        text: qsTr("Microphone input")
        font.weight: Font.DemiBold
    }

    StyledText {
        Layout.fillWidth: true
        visible: !inputs.visible
        text: qsTr("No microphone inputs available")
        color: Theme.textSurfaceVariant
    }

    DeviceList {
        id: inputs
        devices: page.devices.filter(node => !node.isSink)
        activeDevice: page.source
        glyph: Icons.microphone
        onSelected: device => Pipewire.preferredDefaultAudioSource = device
    }

    StyledText {
        Layout.fillWidth: true
        visible: volumeRow.visible
        text: qsTr("Microphone volume")
        font.weight: Font.DemiBold
    }

    RowLayout {
        id: volumeRow

        Layout.fillWidth: true
        visible: !!page.micAudio
        spacing: Theme.spacingS

        MdIcon {
            Layout.preferredWidth: Theme.px(28)
            codepoint: page.micAudio?.muted ? Icons.microphoneOff : Icons.microphone
        }

        Slider {
            id: micVolume

            objectName: "microphoneVolume"
            Layout.fillWidth: true
            activeFocusOnTab: true
            keyboardStep: false
            Accessible.name: qsTr("Microphone volume")
            value: page.micAudio?.volume ?? 0
            tone: page.micAudio?.muted ? "muted" : "normal"
            onMoved: ratio => {
                if (page.micAudio)
                    page.micAudio.volume = Theme.clamp(ratio, 0, 1);
            }
            // The slider sets 0–100%, but a source may already be boosted by
            // another mixer. Step down from that level without jumping to 100%.
            Keys.onLeftPressed: if (page.micAudio) page.micAudio.volume = Math.max(0, value - 0.05)
            Keys.onRightPressed: if (value < 1) moved(value + 0.05)
        }

        StyledText {
            text: page.micAudio?.muted ? qsTr("%1% · Muted").arg(Math.round(micVolume.value * 100))
                                      : Math.round(micVolume.value * 100) + "%"
            font.pixelSize: Theme.fontSmall
            color: Theme.textSurfaceVariant
        }
    }

    PwObjectTracker {
        objects: page.shown ? [page.sink, page.source].filter(node => node !== null) : []
    }
}
