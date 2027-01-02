import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs

// Settings About page: branded overview card plus version, commit, theme, license, and config path.
ColumnLayout {
    id: page

    property bool shown: false
    Layout.fillWidth: true
    spacing: Theme.spacingM
    visible: shown

    readonly property var metadata: {
        try {
            return JSON.parse(buildInfo.text()) || {};
        } catch (_) {
            return {};
        }
    }
    readonly property string packagedCommit: typeof metadata.commit === "string" ? metadata.commit.trim() : ""
    readonly property string versionText: typeof metadata.version === "string" ? metadata.version.trim() : ""
    readonly property string commitText: packagedCommit || checkoutCommit
    property string checkoutCommit: ""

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

    // Overview card
    Item {
        Layout.fillWidth: true
        implicitHeight: heroRow.implicitHeight + Theme.spacingL * 2

        Surface {
            anchors.fill: parent
            radius: Theme.radiusLarge
            color: Theme.surfaceContainer
            shadow: false
        }

        RowLayout {
            id: heroRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Theme.spacingL
            anchors.rightMargin: Theme.spacingL
            spacing: Theme.spacingM

            Rectangle {
                implicitWidth: Theme.px(44)
                implicitHeight: Theme.px(44)
                radius: Theme.radiusFull
                color: Theme.primaryContainer

                MdIcon {
                    anchors.centerIn: parent
                    codepoint: Icons.nixos
                    color: Theme.textPrimaryContainer
                    font.pixelSize: Theme.iconPx(22)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.px(2)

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
                    font.pixelSize: Theme.fontSmall
                    color: Theme.textSurfaceVariant
                }
            }
        }
    }

    // Details card
    Item {
        Layout.fillWidth: true
        implicitHeight: detailCol.implicitHeight

        Surface {
            anchors.fill: parent
            radius: Theme.radiusLarge
            color: Theme.surfaceContainer
            shadow: false
        }

        component DetailRow: Item {
            id: detail
            required property string label
            required property string value
            property bool showDivider: true

            Layout.fillWidth: true
            visible: value !== ""
            implicitHeight: visible ? rowLayout.implicitHeight + Theme.spacingM * 2 : 0

            Divider {
                visible: detail.showDivider
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Theme.spacingM
                anchors.rightMargin: Theme.spacingM
            }

            RowLayout {
                id: rowLayout
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: Theme.spacingM
                anchors.rightMargin: Theme.spacingM
                spacing: Theme.spacingM

                StyledText {
                    text: detail.label
                    color: Theme.textSurfaceVariant
                }
                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideMiddle
                    textFormat: Text.PlainText
                    text: detail.value
                }
            }
        }

        ColumnLayout {
            id: detailCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 0

            DetailRow {
                label: qsTr("Version")
                value: page.versionText
                showDivider: false
            }
            DetailRow {
                label: qsTr("Commit")
                value: page.commitText
                showDivider: page.versionText !== ""
            }
            DetailRow {
                label: qsTr("Active theme")
                value: Theme.name
                showDivider: page.versionText !== "" || page.commitText !== ""
            }
            DetailRow {
                label: qsTr("License")
                value: "MIT"
            }
            DetailRow {
                label: qsTr("Settings file")
                value: Settings.path
            }
        }
    }
}
