import QtQuick
import QtQuick.Layouts
import Quickshell
import qs

// Wi-Fi picker UI for Quick Settings, backed by the WifiService singleton.
QsPage {
    id: page

    codepoint: Icons.wifi
    title: qsTr("Wi-Fi")

    onShownChanged: {
        WifiService.askSsid = "";
        WifiService.error = "";
        if (shown) {
            WifiService.refresh(true);
            list.forceActiveFocus();
        }
    }
    Component.onCompleted: if (shown) {
        WifiService.refresh(true);
        list.forceActiveFocus();
    }

    // -- Header actions and visual tree -------------------------------------
    trailing: [
        Button {
            implicitWidth: Theme.px(28)
            implicitHeight: Theme.px(28)
            enabled: WifiService.radioOn && !WifiService.scanning
            opacity: enabled ? 1 : Theme.dim(0.5)
            onClicked: WifiService.scan("yes")

            Spinner {
                anchors.centerIn: parent
                running: WifiService.scanning
                codepoint: Icons.refresh
            }
            MdIcon {
                anchors.centerIn: parent
                visible: !WifiService.scanning
                codepoint: Icons.refresh
            }
        },
        Switch {
            checked: WifiService.radioOn
            enabled: WifiService.radioKnown && !WifiService.radioToggleRunning
            onToggled: WifiService.setRadio()
        }
    ]

    // Error banner; click to dismiss.
    Rectangle {
        id: banner
        Layout.fillWidth: true
        visible: WifiService.error !== ""
        implicitHeight: bannerRow.implicitHeight + Theme.spacingS * 2
        radius: Theme.radius
        color: Theme.errorContainer
        border.width: 1
        border.color: Theme.errorOutline

        RowLayout {
            id: bannerRow
            anchors.fill: parent
            anchors.margins: Theme.spacingS
            spacing: Theme.spacingS

            MdIcon {
                codepoint: Icons.alertCircle
                color: Theme.textPanelError
            }
            StyledText {
                Layout.fillWidth: true
                text: WifiService.error
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                font.pixelSize: Theme.fontSmall
            }
            MdIcon {
                codepoint: Icons.close
                font.pixelSize: Theme.iconPx(14)
                color: Theme.textSurfaceVariant
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: WifiService.error = ""
        }
    }

    QsEmpty {
        visible: WifiService.radioKnown && !WifiService.radioOn
        codepoint: Icons.wifiOff
        title: qsTr("Wi-Fi is turned off")
        detail: WifiService.wired !== "" ? qsTr("Connected by cable: %1").arg(WifiService.wired) : ""
        actionText: qsTr("Turn on")
        onAction: WifiService.setRadio()
    }

    QsEmpty {
        visible: WifiService.radioOn && !WifiService.hasDevice && !WifiService.probingDevices
        codepoint: Icons.wifiOff
        title: qsTr("No Wi-Fi adapter found")
        detail: qsTr("NetworkManager reports no wireless device.")
    }

    QsEmpty {
        visible: WifiService.radioOn && WifiService.hasDevice && WifiService.sorted.length === 0
        busy: WifiService.listBusy
        codepoint: Icons.wifiStrength4
        title: busy ? qsTr("Looking for networks\u2026") : qsTr("No networks found")
        actionText: busy ? "" : qsTr("Scan again")
        onAction: WifiService.scan("yes")
    }

    QsList {
        id: list

        Layout.preferredHeight: Math.min(contentHeight, 304)
        visible: WifiService.radioOn && count > 0
        model: ScriptModel {
            values: WifiService.sorted
            objectProp: "ssid"
        }

        onVisibleChanged: if (visible && page.shown) forceActiveFocus()
        onActivated: row => WifiService.activate(row.networkEntry)

        delegate: ColumnLayout {
            id: entry

            required property var modelData
            required property int index
            readonly property var networkEntry: modelData
            readonly property bool known: WifiService.isSaved(networkEntry.ssid)
            readonly property bool busy: WifiService.connecting === networkEntry.ssid
            readonly property bool asking: WifiService.askSsid === networkEntry.ssid
            property real reveal: asking ? 1 : 0

            width: ListView.view.width
            spacing: 0
            Behavior on reveal { NumberAnimation { duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.emphasized } }
            onAskingChanged: if (asking) {
                passwordInput.text = "";
                passwordInput.focusInput();
            }

            QsRow {
                Layout.fillWidth: true
                codepoint: ShellState.wifiGlyph(entry.networkEntry.signal / 100)
                iconColor: entry.networkEntry.inUse ? Theme.accent : Theme.textSurface
                title: entry.networkEntry.ssid
                busy: entry.busy
                highlighted: entry.networkEntry.inUse
                current: list.keyActive && list.activeFocus && list.cursor === entry.index
                subtitle: {
                    if (entry.busy)
                        return qsTr("Connecting\u2026");
                    var parts = [];
                    if (entry.networkEntry.inUse)
                        parts.push(qsTr("Connected"));
                    else if (entry.known)
                        parts.push(qsTr("Saved"));
                    else if (entry.networkEntry.secured)
                        parts.push(qsTr("Secured"));
                    else
                        parts.push(qsTr("Open"));
                    if (entry.networkEntry.secured && entry.networkEntry.security !== "")
                        parts.push(entry.networkEntry.security);
                    parts.push(entry.networkEntry.signal + "%");
                    return parts.join(" \u00b7 ");
                }
                onClicked: {
                    list.cursor = entry.index;
                    WifiService.activate(entry.networkEntry);
                }
                onHoveredChanged: if (hovered) {
                    list.keyActive = false;
                    list.cursor = entry.index;
                }

                MdIcon {
                    visible: entry.networkEntry.secured
                    codepoint: Icons.lock
                    font.pixelSize: Theme.iconPx(14)
                    color: Theme.textSurfaceVariant
                }
                ActionButton {
                    visible: entry.networkEntry.inUse
                    implicitHeight: Theme.px(26)
                    text: qsTr("Disconnect")
                    onClicked: WifiService.disconnect()
                }
            }

            // Inline password prompt for new secured networks.
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.px(42) * entry.reveal
                visible: entry.reveal > 0.01
                clip: true
                opacity: entry.reveal

                RowLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Theme.spacingS + Theme.px(26) + Theme.spacingS
                    anchors.rightMargin: Theme.spacingS
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacingS

                    TextField {
                        id: passwordInput
                        Layout.fillWidth: true
                        implicitHeight: Theme.px(32)
                        echoMode: eye.reveal ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "\u2022"
                        selectByMouse: true
                        placeholder: qsTr("Password")
                        placeholderColor: Theme.outline
                        placeholderItalic: false
                        onAccepted: if (text !== "") WifiService.connectTo(entry.networkEntry, text)
                        Keys.onEscapePressed: event => {
                            WifiService.askSsid = "";
                            list.forceActiveFocus();
                            event.accepted = true;
                        }
                        trailing: IconButton {
                            id: eye
                            property bool reveal: false
                            implicitWidth: Theme.px(24)
                            codepoint: reveal ? Icons.eyeOff : Icons.eye
                            icon.font.pixelSize: Theme.iconPx(14)
                            onClicked: reveal = !reveal
                        }
                    }

                    ActionButton {
                        implicitWidth: Theme.px(78)
                        implicitHeight: Theme.px(30)
                        text: qsTr("Connect")
                        filled: true
                        opacity: passwordInput.text !== "" ? 1 : Theme.dim(0.5)
                        onClicked: if (passwordInput.text !== "") WifiService.connectTo(entry.networkEntry, passwordInput.text)
                    }
                }
            }
        }
    }

    // Re-scan while the page is open.
    Timer {
        interval: 15000
        running: page.shown && WifiService.radioOn
        repeat: true
        onTriggered: WifiService.scan("auto")
    }
}
