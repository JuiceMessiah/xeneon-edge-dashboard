pragma Singleton

import QtQuick
import Quickshell

// Catppuccin Mocha palette + Material 3 tokens for the Xeneon Edge dashboard
Singleton {
    // Catppuccin Mocha
    readonly property color crust: "#11111b"
    readonly property color mantle: "#181825"
    readonly property color base: "#1e1e2e"
    readonly property color surface0: "#313244"
    readonly property color surface1: "#45475a"
    readonly property color surface2: "#585b70"
    readonly property color overlay0: "#6c7086"
    readonly property color overlay1: "#7f849c"
    readonly property color subtext0: "#a6adc8"
    readonly property color subtext1: "#bac2de"
    readonly property color text: "#cdd6f4"
    readonly property color lavender: "#b4befe"
    readonly property color blue: "#89b4fa"
    readonly property color sapphire: "#74c7ec"
    readonly property color teal: "#94e2d5"
    readonly property color green: "#a6e3a1"
    readonly property color yellow: "#f9e2af"
    readonly property color peach: "#fab387"
    readonly property color red: "#f38ba8"
    readonly property color pink: "#f5c2e7"
    readonly property color mauve: "#cba6f7"

    // M3 roles mapped onto Mocha (matches the Discord/Spotify setup: crust gaps, mantle islands)
    readonly property color background: crust
    // islands are slightly see-through so the blurred wallpaper shows (like the 88% apps)
    readonly property color surface: Qt.alpha(mantle, 0.72)
    readonly property color surfaceHigh: Qt.alpha(base, 0.78)
    readonly property color surfaceHighest: surface0
    readonly property color primary: mauve
    readonly property color onPrimary: crust
    readonly property color secondary: lavender
    readonly property color tertiary: pink
    readonly property color outline: surface1

    // Shape (M3 corner scale)
    readonly property int radiusSmall: 12
    readonly property int radiusMedium: 20
    readonly property int radiusLarge: 28
    readonly property int radiusFull: 999

    // Spacing
    readonly property int gap: 16
    readonly property int pad: 20

    // Touch: at ~183 PPI, 64px ≈ 9 mm minimum target; primary actions 80px+
    readonly property int touchTarget: 64
    readonly property int touchPrimary: 80

    // Glance-readable text sizes (px)
    readonly property int textSecondary: 18
    readonly property int textBody: 20
    readonly property int textHero: 44

    // Inverse of a colour (icons on Hue surfaces take the inverse of what's underneath)
    function inverse(c) {
        const q = Qt.color(c);
        return Qt.rgba(1 - q.r, 1 - q.g, 1 - q.b, 1);
    }

    // Accessibility: no spinning disc, flat progress line, no ambient visualizer motion
    readonly property bool reducedMotion: false


    // Type
    readonly property string font: "Rubik"
    readonly property string iconFont: "Material Symbols Rounded"

    // Motion (M3 standard / emphasized)
    readonly property int durShort: 150
    readonly property int durMedium: 300
    readonly property int durLong: 500
}
