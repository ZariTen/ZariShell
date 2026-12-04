import QtQuick
import Quickshell

Scope {
    readonly property alias window: panel

    DropPanel {
        id: panel
        name: "sound"
        cardWidth: Theme.widthPx(380)

        SoundPage {
            shown: panel.open
            showBack: false
        }
    }
}