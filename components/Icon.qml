import QtQuick

// Material Symbols Rounded glyph (by ligature name, e.g. "play_arrow")
Text {
    property real size: 28
    property bool filled: false

    font.family: Theme.iconFont
    font.pixelSize: size
    font.variableAxes: ({ "FILL": filled ? 1 : 0, "wght": 500, "opsz": Math.min(48, Math.max(20, size)) })
    color: Theme.text
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
