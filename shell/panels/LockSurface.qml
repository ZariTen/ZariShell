import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs

// Lock screen UI: backdrop, clock, logon card and a bottom bar.
Item {
    id: surface

    // -- Public API ---------------------------------------------------------
    required property var lock

    // -- Internal state -----------------------------------------------------
    property string realName: Quickshell.env("USER") || "user"

    // -- Visual tree --------------------------------------------------------
    // -- Background ---------------------------------------------------------
    Backdrop {
        anchors.fill: parent
        source: Theme.fileUrl(Wallpaper.path)
        role: "lock"
    }

    // -- Clock --------------------------------------------------------------
    LogonClock {
        y: parent.height * 0.12
    }

    // -- Logon card ---------------------------------------------------------
    LogonCard {
        id: card
        y: parent.height * 0.42

        Avatar {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Theme.avatarSize
            implicitHeight: Theme.avatarSize
            user: Quickshell.env("USER") || ""
            home: Quickshell.env("HOME") || ""
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: surface.realName
            font.pixelSize: Theme.fontHeadline
            font.weight: Font.Medium
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: -Theme.spacingS
            text: qsTr("Locked")
            color: Theme.textSurfaceVariant
            font.pixelSize: Theme.fontSmall
        }

        PasswordSubmitRow {
            id: password
            busy: surface.lock.busy
            placeholder: surface.lock.busy ? qsTr("Checking\u2026") : qsTr("Password")
            onSubmitted: secret => surface.lock.tryUnlock(secret)
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            visible: text !== ""
            text: surface.lock.errorText
            color: Theme.error
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            visible: KeyboardLayout.capsLock
            text: qsTr("Caps Lock is on")
            color: Theme.warning
            font.pixelSize: Theme.fontSmall
        }
    }

    // -- Bottom bar: branding, media, battery -------------------------------
    LogonBar {
        Item { Layout.fillWidth: true }

        Button {
            id: lockMediaButton
            property var player: ShellState.player
            readonly property real maxTitleWidth: Theme.px(320)
            readonly property string titleText: ShellState.mediaTitle(player)

            visible: player !== null
            implicitWidth: lockMediaIcon.implicitWidth
                + (lockMediaTitle.visible ? lockMedia.spacing + Math.min(Math.ceil(lockMediaTitle.implicitWidth), maxTitleWidth) : 0)
                + Theme.spacingM * 2
            implicitHeight: Theme.px(32)
            onClicked: if (player && player.canTogglePlaying) player.togglePlaying()

            RowLayout {
                id: lockMedia
                anchors.fill: parent
                anchors.leftMargin: Theme.spacingM
                anchors.rightMargin: Theme.spacingM
                spacing: Theme.spacingS
                clip: true
                MdIcon {
                    id: lockMediaIcon
                    Layout.alignment: Qt.AlignVCenter
                    codepoint: lockMediaButton.player && lockMediaButton.player.isPlaying ? Icons.pause : Icons.play
                    color: Theme.accent
                }
                StyledText {
                    id: lockMediaTitle
                    visible: text !== ""
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.maximumWidth: lockMediaButton.maxTitleWidth
                    Layout.alignment: Qt.AlignVCenter
                    maximumLineCount: 1
                    textFormat: Text.PlainText
                    text: lockMediaButton.titleText
                }
            }
        }

        Item { Layout.fillWidth: true }

        RowLayout {
            visible: UPower.displayDevice.ready && UPower.displayDevice.isLaptopBattery
            spacing: Theme.spacingXs
            MdIcon {
                codepoint: UPower.displayDevice.state === UPowerDeviceState.Charging ? Icons.batteryCharging : Icons.batteryFull
            }
            StyledText {
                text: Math.round(UPower.displayDevice.percentage) + "%"
            }
        }
    }

    // -- Background objects -------------------------------------------------
    // Resolve the account through NSS, including non-local passwd providers.
    Process {
        id: userQuery
        property string output: ""
        running: Quickshell.env("USER") !== ""
        command: ["getent", "--", "passwd", Quickshell.env("USER")]
        stdout: StdioCollector {
            onStreamFinished: userQuery.output = text
        }
        onExited: (exitCode, exitStatus) => {
            surface.realName = exitCode === 0 ? UserAccounts.realName(userQuery.output, Quickshell.env("USER")) : Quickshell.env("USER");
        }
    }

    Connections {
        target: surface.lock
        function onFailed() {
            password.text = "";
            card.shake();
            password.focusInput();
        }
    }
}
