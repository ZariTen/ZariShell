import QtQuick
import "Icons.js" as Icons
import "UserAccounts.js" as UserAccounts
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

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
            visible: ShellState.player !== null
            implicitWidth: lockMedia.implicitWidth + Theme.spacingM * 2
            implicitHeight: Theme.px(32)
            onClicked: if (ShellState.player && ShellState.player.canTogglePlaying) ShellState.player.togglePlaying()

            RowLayout {
                id: lockMedia
                anchors.centerIn: parent
                spacing: Theme.spacingS
                MdIcon {
                    codepoint: ShellState.player && ShellState.player.isPlaying ? Icons.pause : Icons.play
                    color: Theme.accent
                }
                StyledText {
                    Layout.maximumWidth: Theme.px(320)
                    text: ShellState.player ? (ShellState.player.trackTitle || ShellState.player.identity) : ""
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
