import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland
import qs.components
import qs.services

// Left column: everything at a glance, no tabs.
// CPU/GPU gauges, RAM, disk, network strip. Tap the CPU or RAM card for the process sheet.
// Colour families: CPU/RAM = Mauve, GPU/VRAM = Blue, disk = Green, network = Teal/Peach.
Item {
    id: root

    // ---- game mode: same windows Caelestia tags as games (steam_app_*, gamescope) ----
    // When nothing is focused (e.g. you clicked the Edge's empty workspace), keep the last state.
    readonly property var activeWindow: ToplevelManager.activeToplevel
    property bool gameMode: false
    property string gameTitle: ""
    onActiveWindowChanged: {
        if (!activeWindow) return;
        gameMode = /^(steam_app_\d+|steam_app_default|gamescope)$/.test(activeWindow.appId ?? "");
        if (gameMode) gameTitle = activeWindow.title ?? "";
    }
    onGameModeChanged: if (gameMode) sheet.close()

    function tempColour(t) {
        return t >= 85 ? Theme.red : t >= 75 ? Theme.peach : Theme.text;
    }

    component InfoChip: Rectangle {
        id: chip
        property string icon
        property string text
        property color tint: Theme.subtext1
        property color textColour: Theme.text
        implicitHeight: 44
        implicitWidth: chipRow.implicitWidth + 28
        radius: height / 2
        color: Theme.surfaceHighest
        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: 6
            Icon { text: chip.icon; size: 24; filled: true; color: chip.tint; anchors.verticalCenter: parent.verticalCenter }
            Txt { text: chip.text; size: Theme.textSecondary; font.weight: Font.Medium; color: chip.textColour; anchors.verticalCenter: parent.verticalCenter }
        }
    }

    component LoadCard: Card {
        id: lc
        property string title
        property real load
        property color accent
        default property alias chips: chipRow.data
        signal tapped
        Layout.fillWidth: true
        Layout.fillHeight: true

        Gauge {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 12
            width: Math.min(parent.width - 24, parent.height - 80)
            height: width
            value: lc.load
            color: lc.accent
            thickness: 18
            Column {
                anchors.centerIn: parent
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(lc.load * 100) + "%"; size: Theme.textHero + 4; font.weight: Font.DemiBold }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: lc.title; size: Theme.textBody; color: lc.accent; font.weight: Font.Medium }
            }
        }
        Row {
            id: chipRow
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 14
            spacing: 8
        }
        Pressable { anchors.fill: parent; radius: lc.radius; onClicked: lc.tapped() }
    }

    component BarRow: Card {
        id: br
        property string title
        property string icon
        property real used
        property real total
        property color accent
        property string valueText
        property string detail: ""
        property int detailAlign: Text.AlignRight
        signal tapped
        readonly property real frac: total > 0 ? used / total : 0
        Layout.fillWidth: true

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 14
            Icon { text: br.icon; size: 32; filled: true; color: br.accent }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    Txt { text: br.title; size: Theme.textBody; font.weight: Font.Medium }
                    Item { Layout.fillWidth: true }
                    Txt { text: br.valueText; size: Theme.textBody; color: Theme.subtext1 }
                }
                Rectangle {
                    Layout.fillWidth: true
                    height: 12
                    radius: 6
                    color: Theme.surfaceHighest
                    Rectangle {
                        height: parent.height
                        radius: 6
                        width: Math.max(height, parent.width * br.frac)
                        color: br.accent
                        Behavior on width { NumberAnimation { duration: Theme.durLong; easing.type: Easing.OutCubic } }
                    }
                }
                Txt {
                    Layout.fillWidth: true
                    visible: br.detail !== ""
                    text: br.detail
                    size: Theme.textSecondary
                    color: Theme.subtext0
                    horizontalAlignment: br.detailAlign
                }
            }
        }
        Pressable { anchors.fill: parent; radius: br.radius; onClicked: br.tapped() }
    }

    GameColumn {
        anchors.fill: parent
        visible: opacity > 0
        opacity: root.gameMode ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durMedium } }
        gameTitle: root.gameTitle
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.gap
        visible: opacity > 0
        opacity: root.gameMode ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.durMedium } }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.gap

            LoadCard {
                title: "CPU"
                load: Stats.cpu
                accent: Theme.mauve
                onTapped: sheet.open("cpu")
                InfoChip { icon: "thermostat"; text: Math.round(Stats.cpuTemp) + " °C"; tint: root.tempColour(Stats.cpuTemp) === Theme.text ? Theme.mauve : root.tempColour(Stats.cpuTemp); textColour: root.tempColour(Stats.cpuTemp) }
                // makes the tap target explain itself
                InfoChip { icon: "list_alt"; text: "Processes ›"; tint: Theme.mauve; color: Qt.alpha(Theme.mauve, 0.18) }
            }
            LoadCard {
                title: "GPU"
                load: Stats.gpu
                accent: Theme.blue
                InfoChip { icon: "thermostat"; text: Math.round(Stats.gpuTemp) + " °C"; tint: root.tempColour(Stats.gpuTemp) === Theme.text ? Theme.blue : root.tempColour(Stats.gpuTemp); textColour: root.tempColour(Stats.gpuTemp) }
                InfoChip { icon: "stacks"; text: (Stats.vramUsed / 1073741824).toFixed(1) + " / " + Math.round(Stats.vramTotal / 1073741824) + " GB"; tint: Theme.blue }
            }
        }

        BarRow {
            Layout.preferredHeight: 112
            title: "RAM"
            detailAlign: Text.AlignLeft
            detail: Procs.groups.slice().sort((a, b) => b.mem - a.mem).slice(0, 3)
                .map(g => g.name + " " + Stats.formatBytes(g.mem)).join("  ·  ") + "   ›"
            icon: "memory_alt"
            used: Stats.ramUsed
            total: Stats.ramTotal
            accent: Theme.mauve
            valueText: Stats.formatBytes(Stats.ramUsed) + " / " + Stats.formatBytes(Stats.ramTotal, 0)
            onTapped: sheet.open("mem")
        }

        BarRow {
            Layout.preferredHeight: 112
            title: "Disk"
            icon: "hard_drive"
            used: Stats.diskUsed
            total: Stats.diskTotal
            accent: Theme.green
            valueText: Stats.formatBytes(Stats.diskUsed, 0) + " / " + Stats.formatBytes(Stats.diskTotal)
            detail: "R " + Stats.formatRate(Stats.diskRead) + "   W " + Stats.formatRate(Stats.diskWrite) + "   ·   " + Math.round(Stats.diskTemp) + " °C"
        }

        // network strip: current rates + smoothed activity
        Card {
            Layout.fillWidth: true
            Layout.preferredHeight: 104
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                spacing: 16
                ColumnLayout {
                    spacing: 2
                    Layout.preferredWidth: 170
                    Txt { text: "↓ " + Stats.formatRate(Stats.rxRate); size: Theme.textBody; font.weight: Font.Medium; color: Theme.teal }
                    Txt { text: "↑ " + Stats.formatRate(Stats.txRate); size: Theme.textBody; font.weight: Font.Medium; color: Theme.peach }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.topMargin: 8
                    Layout.bottomMargin: 10
                    spacing: 2
                    Txt {
                        // scale label in its own space above the chart
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignRight
                        text: "scale " + Stats.formatRate(spark.scaleMax) + "  ·  3 min"
                        size: Theme.textSecondary
                        color: Theme.overlay1
                    }
                    Sparkline {
                        id: spark
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }
            }
        }
    }

    ProcessSheet {
        id: sheet
        anchors.fill: parent
        z: 10
    }
}
