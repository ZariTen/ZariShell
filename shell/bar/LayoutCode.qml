import QtQuick
import qs

// Active keyboard layout code ("US", "BR") at a fixed width: the widest of
// the configured codes, so switching layouts never moves the neighbours.
// Same font and weight as the bar's other small text.
Item {
    id: root

    property real maxWidth: 0
    readonly property int naturalWidth: {
        metrics.font; // re-measure when the font changes
        var widest = 0;
        for (var i = 0; i < KeyboardLayout.codes.length; i++)
            widest = Math.max(widest, metrics.advanceWidth(KeyboardLayout.codes[i]));
        return Math.ceil(widest);
    }

    implicitWidth: maxWidth > 0 ? Math.min(naturalWidth, maxWidth) : naturalWidth
    implicitHeight: label.implicitHeight

    StyledText {
        id: label
        anchors.centerIn: parent
        width: root.maxWidth > 0 ? root.maxWidth : implicitWidth
        horizontalAlignment: Text.AlignHCenter
        text: KeyboardLayout.code
        font.pixelSize: Theme.fontSmall
        fontSizeMode: root.maxWidth > 0 ? Text.HorizontalFit : Text.FixedSize
        minimumPixelSize: Theme.px(7)
        elide: Text.ElideNone
    }

    FontMetrics {
        id: metrics
        font: label.font
    }
}
