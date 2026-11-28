// Xeneon Edge touch dashboard: system stats | music | Philips Hue
// Run with: qs -c edge -n -d

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs.components
import qs.modules

ShellRoot {
    PanelWindow {
        id: win

        // the Xeneon Edge, by model name (falls back to its port)
        screen: Quickshell.screens.find(s => (s.model || "").toUpperCase().includes("XENEON"))
            ?? Quickshell.screens.find(s => s.name === "DP-1")
            ?? null

        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: Theme.background

        // ---- backdrop: Caelestia's current wallpaper, blurred and tinted ----
        FileView {
            id: wallFile
            path: Quickshell.env("HOME") + "/.local/state/caelestia/wallpaper/path.txt"
            watchChanges: true
            onFileChanged: reload()
        }
        Image {
            id: wall
            anchors.fill: parent
            source: wallFile.loaded ? "file://" + wallFile.text().trim() : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 1280 // it gets blurred anyway; keeps memory low
            visible: false
        }
        MultiEffect {
            anchors.fill: parent
            source: wall
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            saturation: 0.15
            visible: wall.status === Image.Ready
        }
        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(Theme.crust, 0.55)
        }
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "edge-dashboard"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        RowLayout {
            anchors.fill: parent
            anchors.margins: Theme.gap
            spacing: Theme.gap

            StatsColumn {
                Layout.preferredWidth: 640
                Layout.fillHeight: true
            }
            MediaCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
            HueColumn {
                Layout.preferredWidth: 640
                Layout.fillHeight: true
            }
        }

        // clock / date + weather, at the very centre top of the display
        ClockPill {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Theme.gap + 24 // = media card padding: centred with the Mixer/player chips
            z: 5
        }
    }
}
