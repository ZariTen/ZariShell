import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Polkit
import qs

// Polkit authentication prompt shown on the focused monitor.
Scope {
    id: root

    // -- State --------------------------------------------------------------
    readonly property bool requested: agent.isActive && agent.flow !== null
    property bool mounted: requested

    onRequestedChanged: {
        if (requested) {
            unloadTimer.stop();
            mounted = true;
        } else if (mounted) {
            unloadTimer.restart();
        }
    }

    // -- Visual tree --------------------------------------------------------
    LazyLoader {
        active: root.mounted

        ModalLayer {
            id: window

            active: root.requested
            keepVisible: card.animating
            layerNamespace: "shell-polkit"
            scrimVisible: true
            scrimColor: Theme.scrimStrong
            dismissOnScrim: false

            readonly property Item secret: secretField.input

            function activatePrompt() {
                screen = ShellState.focusedScreen();
                secret.forceActiveFocus();
            }

            onActiveChanged: {
                if (active)
                    activatePrompt();
            }
            Component.onCompleted: {
                if (active)
                    activatePrompt();
            }

            function submit() {
                if (agent.flow)
                    agent.flow.submit(secret.text);
                secret.text = "";
            }

            function cancel() {
                if (agent.flow)
                    agent.flow.cancelAuthenticationRequest();
            }

            PanelCard {
                id: card
                shown: window.active
                width: Theme.widthPx(420)
                height: column.implicitHeight + Theme.spacingXl * 2

                ColumnLayout {
                    id: column
                    anchors.fill: parent
                    anchors.margins: Theme.spacingXl
                    spacing: Theme.spacingM

                    StyledText {
                        Layout.fillWidth: true
                        Layout.topMargin: -Theme.spacingS
                        text: qsTr("User Account Control")
                        color: Theme.textSurfaceVariant
                        font.pixelSize: Theme.fontSmall
                    }

                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: Theme.px(52)
                        implicitHeight: Theme.px(52)

                        MdIcon {
                            anchors.centerIn: parent
                            codepoint: Icons.shield
                            color: Theme.warning
                            font.pixelSize: Theme.iconPx(26)
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: qsTr("Do you want to allow this action?")
                        font.pixelSize: Theme.fontHeadline - 2
                        font.weight: Font.Bold
                    }

                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        color: Theme.textSurfaceVariant
                        text: agent.flow ? agent.flow.message : ""
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: agent.flow !== null && agent.flow.supplementaryMessage !== ""
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        font.pixelSize: Theme.fontSmall
                        color: agent.flow !== null && agent.flow.supplementaryIsError ? Theme.textPanelError : Theme.textSurfaceVariant
                        text: agent.flow ? agent.flow.supplementaryMessage : ""
                    }

                    TextField {
                        id: secretField
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.spacingS
                        visible: agent.flow !== null && agent.flow.isResponseRequired
                        implicitHeight: Theme.px(48)
                        prominent: true
                        horizontalPadding: Theme.spacingL
                        echoMode: agent.flow !== null && agent.flow.responseVisible ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "\u2022"
                        font.pixelSize: Theme.fontTitle
                        placeholder: agent.flow ? agent.flow.inputPrompt : ""
                        placeholderColor: Theme.outline
                        placeholderItalic: false
                        onAccepted: window.submit()
                        Keys.onEscapePressed: window.cancel()
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        Layout.topMargin: Theme.spacingS
                        spacing: Theme.spacingS

                        ActionButton {
                            text: qsTr("Cancel")
                            onClicked: window.cancel()
                        }

                        ActionButton {
                            text: qsTr("Authenticate")
                            filled: true
                            onClicked: window.submit()
                        }
                    }
                }
            }
        }
    }

    // -- Background objects -------------------------------------------------
    Timer {
        id: unloadTimer
        interval: Theme.durLong + 150
        onTriggered: if (!root.requested) root.mounted = false
    }

    Binding {
        target: ShellState
        property: "polkitActive"
        value: root.requested
    }

    PolkitAgent {
        id: agent
    }
}
