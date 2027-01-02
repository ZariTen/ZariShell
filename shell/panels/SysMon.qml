pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs

// System monitor panel: one row per resource (icon well, label, figures and a
// meter bar). GPU rows only appear when a GPU is detected.
Scope {
    id: root

    // -- Internal constants and helpers -------------------------------------
    readonly property alias window: panel
    readonly property string separatorDot: "  \u00b7  "
    readonly property bool showCpu: Settings.sysmonShowCpu
    readonly property bool showMemory: Settings.sysmonShowMemory
    readonly property bool showGpu: Settings.sysmonShowGpu && SysStats.gpus.length > 0
    readonly property bool showDisks: Settings.sysmonShowDisks && SysStats.disks.length > 0
    readonly property bool hasPrimarySection: showCpu || showMemory || showGpu
    readonly property bool allDisabled: !Settings.sysmonShowCpu
        && !Settings.sysmonShowMemory
        && !Settings.sysmonShowGpu
        && !Settings.sysmonShowDisks

    function formatGigabytes(bytes) {
        var gigabytes = bytes / 1073741824;
        var decimals = bytes >= 107374182400 ? 0 : 1;
        return qsTr("%1 GB").arg(gigabytes.toFixed(decimals));
    }

    function formatTemperature(celsius) {
        if (celsius < 0)
            return "";
        return root.separatorDot + Math.round(celsius) + " \u00b0C";
    }

    function formatPercent(ratio) {
        return Math.round(ratio * 100) + "%";
    }

    // Meter tone shifts normal -> warning -> critical with load.
    function meterTone(ratio) {
        if (ratio > 0.85)
            return "critical";
        if (ratio > 0.6)
            return "warning";
        return "normal";
    }

    // -- Inline components --------------------------------------------------
    component Meter: RowLayout {
        id: meter

        property int codepoint: 0
        property string label: ""
        property string sublabel: ""    // e.g. the GPU model, elided
        property string detail: ""
        property real value: 0
        property bool showBar: true

        Layout.fillWidth: true
        spacing: Theme.spacingM

        Rectangle {
            Layout.preferredWidth: Theme.px(32)
            Layout.preferredHeight: Theme.px(32)
            Layout.alignment: Qt.AlignVCenter
            radius: Theme.radius
            color: Theme.surfaceContainer
            border.width: 1
            border.color: Theme.borderLight

            MdIcon {
                anchors.centerIn: parent
                codepoint: meter.codepoint
                font.pixelSize: Theme.iconPx(18)
                color: Theme.textSurface
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: Theme.spacingXs

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingS

                StyledText {
                    text: meter.label
                    font.weight: Font.DemiBold
                }
                StyledText {
                    Layout.fillWidth: true
                    text: meter.sublabel
                    color: Theme.textSurfaceVariant
                    font.pixelSize: Theme.fontSmall
                }
                StyledText {
                    text: meter.detail
                    color: Theme.textSurfaceVariant
                    font.pixelSize: Theme.fontSmall
                }
            }

            Slider {
                Layout.fillWidth: true
                visible: meter.showBar
                interactive: false
                value: meter.value
                tone: root.meterTone(meter.value)
            }
        }
    }

    // -- Visual tree --------------------------------------------------------
    DropPanel {
        id: panel
        name: "sysmon"
        align: "right"
        cardWidth: Theme.widthPx(380)

        PanelHeader {
            codepoint: Icons.speedometer
            title: qsTr("System monitor")

            IconButton {
                codepoint: Icons.tune
                Accessible.name: qsTr("System monitor settings")
                onClicked: {
                    ShellState.settingsSection = "sysmon";
                    ShellState.panel = "settings";
                }
            }
        }

        QsEmpty {
            objectName: "sysmonEmpty"
            visible: root.allDisabled
            codepoint: Icons.speedometer
            title: qsTr("Everything is hidden")
            detail: qsTr("Enable sections in Settings to show them here.")
            actionText: qsTr("Open settings")
            onAction: {
                ShellState.settingsSection = "sysmon";
                ShellState.panel = "settings";
            }
        }

        Meter {
            objectName: "sysmonCpu"
            visible: root.showCpu
            codepoint: Icons.cpu
            label: qsTr("CPU")
            value: SysStats.cpu
            detail: root.formatPercent(SysStats.cpu) + (Settings.sysmonShowTemperatures ? root.formatTemperature(SysStats.cpuTemp) : "")
        }

        Meter {
            objectName: "sysmonMemory"
            visible: root.showMemory
            codepoint: Icons.memory
            label: qsTr("Memory")
            value: SysStats.mem
            detail: qsTr("%1 / %2 GB").arg(SysStats.memUsedGb.toFixed(1)).arg(SysStats.memTotalGb.toFixed(1)) + root.separatorDot + root.formatPercent(SysStats.mem)
        }

        // Model is the count, so delegates survive the 2s refresh and the
        // bars animate instead of being recreated.
        Repeater {
            model: Settings.sysmonShowGpu ? SysStats.gpus.length : 0

            delegate: ColumnLayout {
                id: gpuRow

                required property int index
                readonly property var gpu: SysStats.gpus[index] || ({})
                readonly property bool isAsleep: gpu.state === "suspended"
                readonly property bool hasBusyRatio: gpu.busy >= 0
                readonly property bool hasClockRatio: !hasBusyRatio && gpu.freq >= 0 && gpu.maxFreq > 0

                Layout.fillWidth: true
                spacing: Theme.spacingM

                Meter {
                    objectName: "sysmonGpu"
                    codepoint: Icons.expansionCard
                    label: SysStats.gpus.length > 1 ? qsTr("GPU %1").arg(gpuRow.index + 1) : qsTr("GPU")
                    sublabel: gpuRow.gpu.name || ""
                    showBar: gpuRow.hasBusyRatio || gpuRow.hasClockRatio
                    value: {
                        if (gpuRow.hasBusyRatio)
                            return gpuRow.gpu.busy;
                        if (gpuRow.hasClockRatio)
                            return gpuRow.gpu.freq / gpuRow.gpu.maxFreq;
                        return 0;
                    }
                    detail: {
                        if (gpuRow.isAsleep)
                            return qsTr("Sleeping");
                        if (gpuRow.hasBusyRatio)
                            return root.formatPercent(gpuRow.gpu.busy) + (Settings.sysmonShowTemperatures ? root.formatTemperature(gpuRow.gpu.temp) : "");
                        if (gpuRow.hasClockRatio)
                            return gpuRow.gpu.freq + " MHz" + (Settings.sysmonShowTemperatures ? root.formatTemperature(gpuRow.gpu.temp) : "");
                        if (Settings.sysmonShowTemperatures && gpuRow.gpu.temp >= 0)
                            return Math.round(gpuRow.gpu.temp) + " \u00b0C";
                        return qsTr("No data");
                    }
                }

                Meter {
                    objectName: "sysmonGpuMemory"
                    visible: Settings.sysmonShowGpuMemory && !gpuRow.isAsleep && gpuRow.gpu.memTotal > 0
                    codepoint: Icons.chip
                    label: qsTr("Video memory")
                    value: gpuRow.gpu.memTotal > 0 ? gpuRow.gpu.memUsed / gpuRow.gpu.memTotal : 0
                    detail: root.formatGigabytes(gpuRow.gpu.memUsed) + " / " + root.formatGigabytes(gpuRow.gpu.memTotal)
                }
            }
        }

        Divider {
            objectName: "sysmonDiskDivider"
            Layout.fillWidth: true
            visible: root.hasPrimarySection && root.showDisks
        }

        Repeater {
            model: Settings.sysmonShowDisks ? SysStats.disks.length : 0

            delegate: Meter {
                id: diskMeter
                objectName: "sysmonDisk"

                required property int index
                readonly property var diskEntry: SysStats.disks[index] || ({ mount: "", size: 0, used: 0 })

                codepoint: Icons.harddisk
                label: diskEntry.mount
                value: diskEntry.size > 0 ? diskEntry.used / diskEntry.size : 0
                detail: root.formatGigabytes(diskEntry.used) + " / " + root.formatGigabytes(diskEntry.size) + root.separatorDot + root.formatPercent(diskMeter.value)
            }
        }
    }
}
