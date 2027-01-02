import QtQuick
import qs

// Tiny mock desktop for the theme picker, drawn from a theme.json's own
// colors and shapes, with the user's bar layout and font. Fallbacks match
// Theme.qml defaults.
Rectangle {
    id: root

    required property var spec

    // Real sizes are scaled down; radii a little less, so shape stays visible.
    readonly property real sizeScale: 0.2
    readonly property real radiusScale: 0.4

    readonly property bool pills: Theme.barPills
    readonly property bool floating: Theme.barFloating
    readonly property string barPosition: Theme.barPosition
    readonly property bool barVertical: Theme.barVertical
    readonly property int barThickness: Math.max(Theme.px(6), Math.round(Theme.barHeight * sizeScale))
    readonly property int barInset: floating ? Theme.px(3) : 0

    function value(sectionName, key, fallbackValue) {
        return Theme.specValue(spec, sectionName, key, fallbackValue);
    }

    function metric(key, fallbackValue) {
        var rawValue = value("metrics", key, fallbackValue);
        return typeof rawValue === "number" ? rawValue : fallbackValue;
    }

    function shapeRadius(key, fallbackValue, itemExtent) {
        return Math.min(Theme.px(metric(key, fallbackValue) * radiusScale), itemExtent / 2);
    }

    function tint(key, fallbackValue) {
        return Theme.specColor(spec, key, fallbackValue);
    }

    implicitWidth: Theme.px(76)
    implicitHeight: Theme.px(48)
    radius: Math.min(Theme.radiusSmall, Theme.px(4))
    clip: true
    color: tint("surface", "#24282e")
    border.width: 1
    border.color: Theme.outlineVariant

    // Bar: one strip, or a pill per group in the Pills bar style.
    Repeater {
        model: root.pills ? [[0, 0.4], [0.7, 0.3]] : [[0, 1]]

        Rectangle {
            required property var modelData
            readonly property real span: (root.barVertical ? root.height : root.width) - root.barInset * 2
            x: root.barPosition === "right"
                ? root.width - root.barInset - root.barThickness
                : root.barPosition === "left"
                    ? root.barInset
                    : root.barInset + span * modelData[0]
            y: root.barPosition === "bottom"
                ? root.height - root.barInset - root.barThickness
                : root.barPosition === "top"
                    ? root.barInset
                    : root.barInset + span * modelData[0]
            width: root.barVertical ? root.barThickness : span * modelData[1]
            height: root.barVertical ? span * modelData[1] : root.barThickness
            radius: root.floating
                ? Math.max(root.shapeRadius("barRadius", 0, root.barThickness), root.shapeRadius("radiusLarge", 8, root.barThickness))
                : 0
            color: root.tint("bar", [0.21, 0.23, 0.26, 0.92])
            border.width: 1
            border.color: root.tint("border", [0, 0, 0, 0.35])

            Rectangle {
                x: root.barVertical ? Math.round((parent.width - width) / 2) : Math.max(Theme.px(3), parent.radius / 2)
                y: root.barVertical ? Math.max(Theme.px(3), parent.radius / 2) : Math.round((parent.height - height) / 2)
                width: Theme.px(4)
                height: width
                radius: width / 2
                color: root.tint("accent", "accent")
            }
        }
    }

    // Panel with a line of text and a highlighted button.
    Rectangle {
        readonly property int margin: Theme.px(4)
        x: root.barPosition === "right" ? margin : parent.width - width - margin
        y: root.barPosition === "bottom" ? margin : parent.height - height - margin
        width: Theme.px(46)
        height: Theme.px(28)
        radius: root.shapeRadius("radiusLarge", 8, height)
        color: root.tint("panel", [0.24, 0.26, 0.30, 0.96])
        border.width: 1
        border.color: root.tint("border", [0, 0, 0, 0.35])

        Text {
            x: Theme.px(5)
            y: Theme.px(3)
            text: "Aa"
            color: root.tint("textSurface", "#ffffff")
            font.family: Theme.font
            font.pixelSize: Theme.px(10)
        }

        Rectangle {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Theme.px(4)
            width: Theme.px(18)
            height: Theme.px(7)
            radius: root.shapeRadius("radius", 5, height)
            color: root.tint("highlight", "accent")
        }
    }
}
