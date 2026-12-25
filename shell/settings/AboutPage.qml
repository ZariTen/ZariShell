import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs

// Settings About page: version, git commit (packaged or checkout), active theme, and license.
ColumnLayout {
    id: page

    property bool shown: false
    Layout.fillWidth: true
    spacing: Theme.spacingS
    visible: shown

    readonly property var metadata: {
        try {
            return JSON.parse(buildInfo.text()) || {};
        } catch (_) {
            return {};
        }
    }
    readonly property string packagedCommit: typeof metadata.commit === "string" ? metadata.commit.trim() : ""
    property string checkoutCommit: ""
    // Test hook: read by tests/about-page.qml while awaiting git rev-parse.
    readonly property bool resolvingCommit: checkout.running

    onShownChanged: if (shown && !packagedCommit && !checkoutCommit && !checkout.running) checkout.running = true
    Component.onCompleted: if (shown && !packagedCommit && !checkoutCommit && !checkout.running) checkout.running = true

    FileView {
        id: buildInfo
        path: Quickshell.shellDir + "/build-info.json"
        blockLoading: true
        printErrors: false
    }

    Process {
        id: checkout
        workingDirectory: Quickshell.shellDir + "/.."
        // Ignore enclosing repositories that don't track this shell.
        command: ["sh", "-c", "git --git-dir=.git --work-tree=. ls-files --error-unmatch -- shell/shell.qml >/dev/null 2>&1 && exec git --git-dir=.git rev-parse --short HEAD"]
        stdout: StdioCollector { id: revisionOutput }
        onExited: code => page.checkoutCommit = code === 0 ? revisionOutput.text.trim() : ""
    }

    StyledText {
        Layout.fillWidth: true
        text: "ZariShell"
        font.pixelSize: Theme.fontTitle
        font.weight: Font.Bold
    }

    StyledText {
        Layout.fillWidth: true
        text: qsTr("A themeable desktop shell for Hyprland, built with Quickshell.")
        wrapMode: Text.WordWrap
        elide: Text.ElideNone
        color: Theme.textSurfaceVariant
    }

    component Detail: RowLayout {
        id: detail
        required property string label
        required property string value

        Layout.fillWidth: true
        visible: value !== ""
        spacing: Theme.spacingM

        StyledText {
            text: detail.label
            color: Theme.textSurfaceVariant
        }
        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            textFormat: Text.PlainText
            text: detail.value
        }
    }

    Detail {
        label: qsTr("Version")
        value: typeof page.metadata.version === "string" ? page.metadata.version.trim() : ""
    }
    Detail {
        label: qsTr("Commit")
        value: page.packagedCommit || page.checkoutCommit
    }
    Detail {
        label: qsTr("Theme")
        value: Theme.name
    }
    Detail {
        label: qsTr("License")
        value: "MIT"
    }
}
