import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import qs

// Quick Settings Sound page: output/input volume with collapsible device
// pickers, plus per-application playback volume sliders.
QsPage {
    id: page

    readonly property var devices: Pipewire.nodes.values.filter(SoundLogic.isAudioDevice)
    readonly property var outputDevices: devices.filter(node => node.isSink)
    readonly property var inputDevices: devices.filter(node => !node.isSink)
    readonly property var appStreams: SoundLogic.sortStreams(Pipewire.nodes.values.filter(SoundLogic.isPlaybackStream))
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var micAudio: source && source.ready ? source.audio : null

    // Which device picker drawer is currently expanded: "" | "output" | "input".
    property string openPicker: ""

    codepoint: Icons.volumeHigh
    title: qsTr("Sound")
    bodySpacing: Theme.spacingM

    onShownChanged: {
        if (shown)
            page.forceActiveFocus();
        else
            openPicker = "";
    }
    Component.onCompleted: if (shown) page.forceActiveFocus()
    onOutputDevicesChanged: {
        if (openPicker === "output" && outputDevices.length <= 1)
            openPicker = "";
    }
    onInputDevicesChanged: {
        if (openPicker === "input" && inputDevices.length <= 1)
            openPicker = "";
    }

    function togglePicker(which, list) {
        openPicker = openPicker === which ? "" : which;
        if (openPicker === which && list) {
            list.cursor = Math.max(0, list.devices.indexOf(list.activeDevice));
            list.forceActiveFocus();
        } else {
            page.forceActiveFocus();
        }
    }

    function resolveStreamIcon(node) {
        if (!node || !node.ready || !node.properties)
            return "";
        var candidates = SoundLogic.iconCandidates(node);
        for (var i = 0; i < candidates.length; i++) {
            var candidate = candidates[i];
            if (candidate.indexOf("/") === 0)
                return "file://" + candidate;
            var direct = Quickshell.iconPath(candidate, true);
            if (direct !== "")
                return direct;
            var entry = DesktopEntries.byId(candidate) || DesktopEntries.heuristicLookup(candidate);
            if (entry && entry.icon) {
                var fromEntry = Quickshell.iconPath(entry.icon, true);
                if (fromEntry !== "")
                    return fromEntry;
            }
        }
        return "";
    }

    // -- Inline components --------------------------------------------------
    component SectionHeader: RowLayout {
        id: header

        required property string label
        required property var devices
        required property var activeDevice
        required property string emptyText
        required property bool expanded
        required property string pickerObjectName
        required property string pickerAccessibleLabel
        signal toggle

        readonly property string activeLabel: SoundLogic.deviceLabel(activeDevice || (devices.length > 0 ? devices[0] : null))

        Layout.fillWidth: true
        spacing: Theme.spacingS

        StyledText {
            text: header.label
            font.weight: Font.DemiBold
        }

        Item {
            visible: header.devices.length > 1
            Layout.fillWidth: true
            Layout.preferredWidth: 0
        }

        Button {
            id: pickerButton

            readonly property real naturalWidth: pickerText.implicitWidth + pickerChevron.implicitWidth + pickerRow.spacing + Theme.spacingS * 2

            objectName: header.pickerObjectName
            visible: header.devices.length > 1
            framed: true
            active: header.expanded
            activeFocusOnTab: true
            implicitHeight: Theme.px(26)
            Layout.fillWidth: true
            Layout.minimumWidth: Theme.px(64)
            Layout.preferredWidth: naturalWidth
            Layout.maximumWidth: naturalWidth
            Accessible.name: header.activeLabel !== ""
                ? header.pickerAccessibleLabel + ": " + header.activeLabel
                : header.pickerAccessibleLabel
            onClicked: header.toggle()

            RowLayout {
                id: pickerRow
                anchors.fill: parent
                anchors.leftMargin: Theme.spacingS
                anchors.rightMargin: Theme.spacingS
                spacing: Theme.spacingXs

                StyledText {
                    id: pickerText
                    Layout.fillWidth: true
                    text: header.activeLabel
                    textFormat: Text.PlainText
                    font.pixelSize: Theme.fontSmall
                }
                MdIcon {
                    id: pickerChevron
                    codepoint: header.expanded ? Icons.chevronUp : Icons.chevronDown
                    font.pixelSize: Theme.iconPx(14)
                    color: Theme.textSurfaceVariant
                }
            }
        }

        StyledText {
            visible: header.devices.length <= 1
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: header.devices.length === 1 ? header.activeLabel : header.emptyText
            textFormat: Text.PlainText
            font.pixelSize: Theme.fontSmall
            color: Theme.textSurfaceVariant
        }
    }

    component DevicePicker: QsList {
        id: list

        required property var devices
        required property var activeDevice
        required property int glyph
        required property bool open
        signal selected(var device)
        signal closed

        activeFocusOnTab: true
        Layout.preferredHeight: visible ? Math.min(contentHeight, Theme.px(150)) : 0
        visible: open && count > 0
        model: ScriptModel {
            values: list.devices
            objectProp: "id"
        }
        onActivated: row => select(row.modelData)
        Keys.onEscapePressed: event => {
            closed();
            event.accepted = true;
        }

        function select(device) {
            if (Pipewire.ready && device && list.devices.includes(device))
                selected(device);
        }

        delegate: Item {
            id: entry

            required property var modelData
            required property int index
            readonly property string title: SoundLogic.deviceLabel(modelData)
            readonly property bool highlighted: modelData === list.activeDevice
            readonly property bool current: list.keyActive && list.activeFocus && list.cursor === index
            signal clicked

            width: ListView.view.width
            implicitHeight: Theme.px(34)

            onClicked: {
                list.cursor = index;
                list.select(modelData);
            }

            Highlight {
                anchors.fill: parent
                radius: Theme.radius
                bordered: true
                level: entry.highlighted ? 0.9 : 0
                Behavior on level { NumberAnimation { duration: Theme.durMedium } }
            }

            HoverLayer {
                id: hover
                onClicked: entry.clicked()
                onContainsMouseChanged: if (containsMouse) {
                    list.keyActive = false;
                    list.cursor = entry.index;
                }
            }

            Highlight {
                anchors.fill: parent
                radius: Theme.radius
                bordered: true
                level: entry.current ? 0.6 : 0
                Behavior on level { NumberAnimation { duration: Theme.durShort } }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacingS
                anchors.rightMargin: Theme.spacingS
                spacing: Theme.spacingS

                MdIcon {
                    codepoint: list.glyph
                    font.pixelSize: Theme.iconPx(16)
                    color: entry.highlighted ? Theme.accent : Theme.textSurfaceVariant
                }
                StyledText {
                    Layout.fillWidth: true
                    text: entry.title
                    textFormat: Text.PlainText
                    font.weight: entry.highlighted ? Font.DemiBold : Font.Normal
                }
                MdIcon {
                    visible: entry.highlighted
                    codepoint: Icons.check
                    font.pixelSize: Theme.iconPx(16)
                    color: Theme.accent
                }
            }
        }
    }

    component AppVolumeRow: ColumnLayout {
        id: appRow

        required property var stream
        readonly property bool ready: !!stream && stream.ready
        readonly property var streamProps: ready ? stream.properties : null
        readonly property var audio: ready ? stream.audio : null
        readonly property string appTitle: {
            var _ = streamProps;
            return SoundLogic.streamTitle(stream, text => qsTr(text));
        }
        readonly property string appSubtitle: {
            var _ = streamProps;
            return SoundLogic.streamSubtitle(stream, appTitle);
        }
        readonly property string iconSource: {
            var _ = streamProps;
            return page.resolveStreamIcon(stream);
        }
        readonly property bool muted: !!audio && audio.muted
        readonly property real volume: audio ? audio.volume : 0

        spacing: Theme.px(2)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingXs

            Item {
                Layout.preferredWidth: Theme.px(16)
                Layout.preferredHeight: Theme.px(16)

                IconImage {
                    id: appIcon
                    anchors.fill: parent
                    visible: appRow.iconSource !== "" && status === Image.Ready
                    source: appRow.iconSource
                    asynchronous: true
                }
                MdIcon {
                    anchors.centerIn: parent
                    visible: !appIcon.visible
                    codepoint: Icons.music
                    font.pixelSize: Theme.iconPx(14)
                    color: Theme.textSurfaceVariant
                }
            }

            StyledText {
                text: appRow.appTitle
                textFormat: Text.PlainText
                font.pixelSize: Theme.fontSmall
                font.weight: Font.Medium
                Layout.fillWidth: appRow.appSubtitle === ""
                Layout.maximumWidth: appRow.appSubtitle !== "" ? Math.max(Theme.px(80), appRow.width * 0.55) : Number.POSITIVE_INFINITY
            }

            StyledText {
                visible: appRow.appSubtitle !== ""
                Layout.fillWidth: true
                text: "\u00b7 " + appRow.appSubtitle
                textFormat: Text.PlainText
                font.pixelSize: Theme.fontSmall
                color: Theme.textSurfaceVariant
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingS

            IconButton {
                activeFocusOnTab: true
                framed: activeFocus
                passWheel: true
                enabled: !!appRow.audio
                Accessible.name: appRow.muted ? qsTr("Unmute %1").arg(appRow.appTitle) : qsTr("Mute %1").arg(appRow.appTitle)
                codepoint: ShellState.volumeGlyph(appRow.volume, !appRow.audio || appRow.muted)
                icon.color: appRow.muted ? Theme.outline : Theme.textSurface
                onClicked: if (appRow.audio) appRow.audio.muted = !appRow.audio.muted
            }

            Slider {
                id: appSlider

                objectName: "appVolume"
                Layout.fillWidth: true
                activeFocusOnTab: true
                keyboardStep: false
                interactive: !!appRow.audio
                Accessible.name: qsTr("%1 volume").arg(appRow.appTitle)
                value: appRow.audio && !appRow.muted ? Math.min(1, appRow.volume) : 0
                tone: appRow.muted ? "muted" : "normal"
                onMoved: ratio => {
                    var audio = appRow.audio;
                    if (audio) {
                        audio.muted = false;
                        audio.volume = Theme.clamp(ratio, 0, 1);
                    }
                }
                Keys.onLeftPressed: if (appRow.audio && !appRow.muted && appRow.audio.volume > 0)
                    appRow.audio.volume = Math.max(0, appRow.audio.volume - 0.05)
                Keys.onRightPressed: if (value < 1) moved(Math.min(1, value + 0.05))
            }

            StyledText {
                Layout.minimumWidth: Theme.px(40)
                horizontalAlignment: Text.AlignRight
                text: appRow.muted
                    ? qsTr("Muted")
                    : qsTr("%1%").arg(Math.round((appSlider.pressed ? appSlider.shown : appRow.volume) * 100))
                font.pixelSize: Theme.fontSmall
                color: Theme.textSurfaceVariant
            }
        }
    }

    // -- Output section -----------------------------------------------------
    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingXs

        SectionHeader {
            label: qsTr("Output")
            devices: page.outputDevices
            activeDevice: page.sink
            emptyText: qsTr("No output devices")
            expanded: page.openPicker === "output"
            pickerObjectName: "outputDevicePicker"
            pickerAccessibleLabel: qsTr("Output device")
            onToggle: page.togglePicker("output", outputs)
        }

        OutputVolume {
            sink: page.sink
        }

        DevicePicker {
            id: outputs
            devices: page.outputDevices
            activeDevice: page.sink
            glyph: Icons.speaker
            open: page.openPicker === "output"
            onSelected: device => {
                Pipewire.preferredDefaultAudioSink = device;
                page.forceActiveFocus();
                page.openPicker = "";
            }
            onClosed: {
                page.forceActiveFocus();
                page.openPicker = "";
            }
        }
    }

    // -- Input section ------------------------------------------------------
    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingXs

        SectionHeader {
            label: qsTr("Input")
            devices: page.inputDevices
            activeDevice: page.source
            emptyText: qsTr("No input devices")
            expanded: page.openPicker === "input"
            pickerObjectName: "inputDevicePicker"
            pickerAccessibleLabel: qsTr("Input device")
            onToggle: page.togglePicker("input", inputs)
        }

        RowLayout {
            id: micVolumeRow

            Layout.fillWidth: true
            visible: !!page.micAudio
            spacing: Theme.spacingS

            IconButton {
                objectName: "microphoneMute"
                activeFocusOnTab: true
                framed: activeFocus
                Accessible.name: page.micAudio?.muted ? qsTr("Unmute microphone") : qsTr("Mute microphone")
                codepoint: page.micAudio?.muted ? Icons.microphoneOff : Icons.microphone
                icon.color: page.micAudio?.muted ? Theme.outline : Theme.textSurface
                onClicked: if (page.micAudio) page.micAudio.muted = !page.micAudio.muted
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
                Layout.minimumWidth: Theme.px(40)
                horizontalAlignment: Text.AlignRight
                text: page.micAudio?.muted
                    ? qsTr("Muted")
                    : qsTr("%1%").arg(Math.round((micVolume.pressed ? micVolume.shown : micVolume.value) * 100))
                font.pixelSize: Theme.fontSmall
                color: Theme.textSurfaceVariant
            }
        }

        DevicePicker {
            id: inputs
            devices: page.inputDevices
            activeDevice: page.source
            glyph: Icons.microphone
            open: page.openPicker === "input"
            onSelected: device => {
                Pipewire.preferredDefaultAudioSource = device;
                page.forceActiveFocus();
                page.openPicker = "";
            }
            onClosed: {
                page.forceActiveFocus();
                page.openPicker = "";
            }
        }
    }

    Divider {
        Layout.fillWidth: true
    }

    // -- Applications section -----------------------------------------------
    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingS

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingS

            StyledText {
                text: qsTr("Apps")
                font.weight: Font.DemiBold
            }

            StyledText {
                visible: apps.count === 0
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                text: qsTr("No apps playing")
                font.pixelSize: Theme.fontSmall
                color: Theme.textSurfaceVariant
            }
        }

        ListView {
            id: apps

            objectName: "appVolumeList"
            Layout.fillWidth: true
            Layout.preferredHeight: visible ? Math.min(contentHeight, Theme.px(220)) : 0
            visible: count > 0
            clip: true
            spacing: Theme.spacingS
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel {
                values: page.appStreams
                objectProp: "id"
            }

            add: Transition {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durMedium }
            }
            remove: Transition {
                NumberAnimation { property: "opacity"; to: 0; duration: Theme.durShort }
            }
            displaced: Transition {
                NumberAnimation { property: "y"; duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.emphasized }
            }

            delegate: AppVolumeRow {
                required property var modelData
                width: ListView.view.width
                stream: modelData
            }
        }
    }

    // Track only the active output/input and playback streams while this page is open.
    PwObjectTracker {
        objects: {
            if (!page.shown)
                return [];
            var tracked = [];
            if (page.sink)
                tracked.push(page.sink);
            if (page.source && tracked.indexOf(page.source) === -1)
                tracked.push(page.source);
            for (var i = 0; i < page.appStreams.length; i++) {
                var stream = page.appStreams[i];
                if (stream && tracked.indexOf(stream) === -1)
                    tracked.push(stream);
            }
            return tracked;
        }
    }
}
