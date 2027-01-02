import QtQuick
import QtQuick.Layouts
import qs

// Anchored dropdown hosting overflow system tray icons under the bar chevron.
DropPanel {
    id: panel
    name: "tray"
    headerHeight: 0
    screen: ShellState.trayScreen || ShellState.focusedScreen()
    anchorCenter: Theme.barVertical ? ShellState.trayAnchorY : ShellState.trayAnchorX
    cardWidth: apps.implicitWidth + Theme.spacingL * 2
    property alias model: apps.model

    function focusApps() {
        if (open)
            apps.forceActiveFocus();
    }

    onOpenChanged: if (open) Qt.callLater(focusApps)
    Component.onCompleted: if (open) Qt.callLater(focusApps)

    TrayItems {
        id: apps
        // GridView emits countChanged(0) before componentComplete() populates the model.
        property bool ready: false
        menuWindow: panel
        maximumWidth: Math.max(cellWidth, (panel.screen ? panel.screen.width : panel.width) - Theme.barInsetLeft - Theme.barInsetRight - Theme.gap * 2 - Theme.spacingL * 2)
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(implicitHeight, Math.max(cellHeight, panel.height - Theme.barInsetTop - Theme.barInsetBottom - Theme.gap * 2 - Theme.spacingL * 2))
        Component.onCompleted: {
            ready = true;
            if (count === 0 && panel.open)
                ShellState.close();
        }
        onCountChanged: if (ready && count === 0 && panel.open) ShellState.close()
    }
}
