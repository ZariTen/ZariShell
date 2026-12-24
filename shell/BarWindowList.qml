import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import "Icons.js" as Icons

// Icons for windows on the bar monitor's active workspace.
RowLayout {
    id: windowList

    required property var monitor

    visible: windowRepeater.count > 0
    spacing: Theme.spacingS

    Divider {
        implicitHeight: Theme.px(26)
    }

    Island {
        spacing: Theme.spacingXs

        Repeater {
            id: windowRepeater
            model: ScriptModel {
                values: {
                    var activeWorkspace = windowList.monitor ? windowList.monitor.activeWorkspace : null;
                    if (!activeWorkspace)
                        return [];
                    return Hyprland.toplevels.values.filter(toplevel => toplevel.workspace === activeWorkspace);
                }
            }

            delegate: Button {
                id: windowButton
                required property var modelData
                readonly property string appId: modelData.wayland ? modelData.wayland.appId : ""
                readonly property var desktopEntry: appId !== "" ? DesktopEntries.heuristicLookup(appId) : null
                readonly property string iconName: desktopEntry ? desktopEntry.icon : appId

                implicitWidth: Theme.px(38)
                implicitHeight: Theme.px(30)
                active: modelData.activated || Hyprland.activeToplevel === modelData
                restyleContent: false
                onClicked: {
                    if (windowButton.modelData.wayland) {
                        windowButton.modelData.wayland.activate();
                    } else {
                        var windowAddress = windowButton.modelData.address;
                        var normalizedAddress = windowAddress.indexOf("0x") === 0 ? windowAddress : "0x" + windowAddress;
                        Hyprland.dispatch("focuswindow address:" + normalizedAddress);
                    }
                }

                IconImage {
                    id: windowIcon
                    anchors.centerIn: parent
                    implicitSize: 20
                    visible: windowButton.iconName !== "" && status === Image.Ready
                    source: windowButton.iconName !== "" ? Quickshell.iconPath(windowButton.iconName, true) : ""
                    asynchronous: true
                }

                MdIcon {
                    anchors.centerIn: parent
                    visible: !windowIcon.visible
                    codepoint: Icons.application
                    color: Theme.textSurfaceVariant
                }
            }
        }
    }
}
