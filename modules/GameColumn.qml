import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services

// Game mode: replaces the left column while a game window is focused.
// GPU-focused: load, all three GPU temps, clocks, power vs. limit, fan, VRAM, plus CPU.
Item {
    id: root

    property string gameTitle: ""

    function tempColour(t) { return t >= 90 ? Theme.red : t >= 80 ? Theme.peach : Theme.text; }

    component Tile: Card {
        id: tile
        property string icon
        property string label
        property string value
        property color accent: Theme.blue
        property real frac: -1           // optional bar 0..1
        Layout.fillWidth: true
        Layout.fillHeight: true
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 4
            RowLayout {
                spacing: 8
                Icon { text: tile.icon; size: 24; filled: true; color: tile.accent }
                Txt { text: tile.label; size: Theme.textSecondary; color: Theme.subtext0 }
            }
            Txt { Layout.fillWidth: true; text: tile.value; size: 28; font.weight: Font.DemiBold }
            Rectangle {
                visible: tile.frac >= 0
                Layout.fillWidth: true
                height: 8
                radius: 4
                color: Theme.surfaceHighest
                Rectangle {
                    height: parent.height
                    radius: 4
                    width: Math.max(height, parent.width * Math.min(1, Math.max(0, tile.frac)))
                    color: tile.accent
                    Behavior on width { NumberAnimation { duration: Theme.durLong; easing.type: Easing.OutCubic } }
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.gap

        // header: which game
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 64
            radius: Theme.radiusFull
            color: Qt.alpha(Theme.blue, 0.18)
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                spacing: 12
                Icon { text: "sports_esports"; size: 30; filled: true; color: Theme.blue }
                Txt { text: "Game mode"; size: Theme.textBody; font.weight: Font.DemiBold; color: Theme.blue }
                Txt { Layout.fillWidth: true; text: root.gameTitle; size: Theme.textBody; color: Theme.subtext1 }
            }
        }

        // GPU load + temperatures
        Card {
            Layout.fillWidth: true
            Layout.preferredHeight: 268
            RowLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 18
                Gauge {
                    Layout.preferredWidth: 236
                    Layout.preferredHeight: 236
                    value: Stats.gpu
                    color: Theme.blue
                    thickness: 18
                    Column {
                        anchors.centerIn: parent
                        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(Stats.gpu * 100) + "%"; size: Theme.textHero + 4; font.weight: Font.DemiBold }
                        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: "GPU"; size: Theme.textBody; color: Theme.blue; font.weight: Font.Medium }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Repeater {
                        model: [
                            { label: "Edge", t: Stats.gpuTemp },
                            { label: "Junction", t: Stats.gpuJunction },
                            { label: "Memory", t: Stats.gpuMemTemp }
                        ]
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Icon { text: "thermostat"; size: 26; filled: true; color: root.tempColour(modelData.t) === Theme.text ? Theme.blue : root.tempColour(modelData.t) }
                            Txt { Layout.fillWidth: true; text: modelData.label; size: Theme.textBody; color: Theme.subtext1 }
                            Txt { text: Math.round(modelData.t) + " °C"; size: 26; font.weight: Font.DemiBold; color: root.tempColour(modelData.t) }
                        }
                    }
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 2
            rowSpacing: Theme.gap
            columnSpacing: Theme.gap

            Tile { icon: "bolt"; label: "Power"; value: Math.round(Stats.gpuPower) + " / " + Math.round(Stats.gpuPowerCap) + " W"; frac: Stats.gpuPower / Stats.gpuPowerCap; accent: Theme.yellow }
            Tile { icon: "speed"; label: "Core clock"; value: Math.round(Stats.gpuClock) + " MHz" }
            Tile { icon: "stacks"; label: "VRAM"; value: (Stats.vramUsed / 1073741824).toFixed(1) + " / " + Math.round(Stats.vramTotal / 1073741824) + " GB"; frac: Stats.vramUsed / Stats.vramTotal }
            Tile { icon: "memory"; label: "Memory clock"; value: Math.round(Stats.gpuMemClock) + " MHz" }
            Tile { icon: "mode_fan"; label: "Fan"; value: Stats.gpuFan > 0 ? Math.round(Stats.gpuFan) + " rpm" : "Idle (0 rpm)"; accent: Theme.teal }
            Tile { icon: "memory"; label: "CPU"; value: Math.round(Stats.cpu * 100) + "%  ·  " + Math.round(Stats.cpuTemp) + " °C"; frac: Stats.cpu; accent: Theme.mauve }
        }
    }
}
