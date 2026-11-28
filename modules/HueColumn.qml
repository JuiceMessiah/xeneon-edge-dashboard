import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.services

// Right column: one room, no tabs. Header + toggle, scenes (2x2), one slider per light.
// All scoping/safety lives in services/Hue.qml; this only renders what it exposes.
Item {
    id: root

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.gap

        // ---------- header: room + group toggle ----------
        Card {
            Layout.fillWidth: true
            Layout.preferredHeight: 104
            color: Hue.anyOn ? Qt.alpha(Theme.yellow, 0.13) : Theme.surface
            Behavior on color { ColorAnimation { duration: Theme.durMedium } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                spacing: 16
                Rectangle {
                    width: 64; height: 64; radius: 32
                    // the room's actual light colour (first light that's on)
                    color: Hue.anyOn ? (Hue.lights.find(l => l.on)?.color ?? Theme.yellow) : Theme.surfaceHighest
                    Behavior on color { ColorAnimation { duration: Theme.durMedium } }
                    Icon { anchors.centerIn: parent; text: Hue.anyOn ? "lightbulb" : "light_off"; size: 36; filled: Hue.anyOn; color: Theme.inverse(parent.color) }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Txt { Layout.fillWidth: true; text: Hue.roomName; size: 28; font.weight: Font.DemiBold }
                    Txt {
                        text: !Hue.connected ? "Connecting…" : Hue.allOn ? "All lights on" : Hue.anyOn ? "Some lights on" : "Lights off"
                        size: Theme.textSecondary
                        color: Theme.subtext0
                    }
                }
                M3Switch {
                    checked: Hue.anyOn
                    onToggled: Hue.setRoomOn(!Hue.anyOn)
                }
            }
            Pressable {
                anchors.fill: parent
                z: -1
                radius: parent.radius
                onClicked: Hue.setRoomOn(!Hue.anyOn)
            }
        }

        // ---------- safety / connection warnings ----------
        Repeater {
            model: Hue.error !== "" ? [Hue.error] : Hue.warnings
            delegate: Rectangle {
                required property string modelData
                Layout.fillWidth: true
                Layout.preferredHeight: 52
                radius: Theme.radiusMedium
                color: Qt.alpha(Theme.red, 0.15)
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 8
                    Icon { text: "warning"; size: 24; color: Theme.red; filled: true }
                    Txt { Layout.fillWidth: true; text: parent.parent.modelData; size: Theme.textSecondary; color: Theme.red }
                }
            }
        }

        // ---------- scenes: 2x2, active = Mauve filled ----------
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: 12
            columnSpacing: 12

            Repeater {
                model: Hue.scenes
                delegate: Rectangle {
                    id: sc
                    required property var modelData
                    readonly property bool active: Hue.activeScene === modelData.id
                    Layout.fillWidth: true
                    Layout.preferredHeight: 80
                    radius: active ? Theme.radiusMedium : Theme.radiusLarge
                    color: active ? Theme.primary : Theme.surface
                    opacity: modelData.safe ? 1 : 0.4
                    border.width: active ? 0 : 1
                    border.color: Qt.alpha(Theme.text, 0.06)
                    Behavior on radius { NumberAnimation { duration: Theme.durShort } }
                    Behavior on color { ColorAnimation { duration: Theme.durMedium } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 16
                        spacing: 14
                        // the scene's actual palette as a swatch
                        Rectangle {
                            id: swatch
                            width: 52; height: 52; radius: 16
                            border.width: 2
                            border.color: sc.active ? Qt.alpha(Theme.crust, 0.35) : Qt.alpha(Theme.text, 0.12)
                            readonly property var cols: sc.modelData.colors.length ? sc.modelData.colors : [Theme.surface1, Theme.surface2]
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: swatch.cols[0] }
                                GradientStop { position: 1; color: swatch.cols[swatch.cols.length - 1] }
                            }
                        }
                        Txt { Layout.fillWidth: true; text: sc.modelData.name; size: Theme.textBody + 2; font.weight: Font.Medium; color: sc.active ? Theme.onPrimary : Theme.text }
                        Icon { visible: sc.active; text: "check"; size: 28; color: Theme.inverse(sc.color) }
                    }
                    Pressable {
                        anchors.fill: parent
                        radius: parent.radius
                        enabled: sc.modelData.safe
                        stateColor: sc.active ? Theme.onPrimary : Theme.text
                        onClicked: Hue.recallScene(sc.modelData.id)
                    }
                }
            }
        }

        // ---------- lights ----------
        Repeater {
            model: Hue.lights
            delegate: Card {
                id: lightCard
                required property var modelData
                readonly property bool on: modelData.on
                Layout.fillWidth: true
                Layout.preferredHeight: 124
                opacity: modelData.reachable ? 1 : 0.45

                property var sendTimer: Timer {
                    interval: 140
                    onTriggered: Hue.setLightBrightness(lightCard.modelData.id, slider.dragValue)
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10
                    RowLayout {
                        Layout.fillWidth: true
                        Txt { Layout.fillWidth: true; text: lightCard.modelData.name; size: Theme.textBody + 2; font.weight: Font.Medium }
                        Txt {
                            text: !lightCard.modelData.reachable ? "Unreachable" : !lightCard.on ? "Off" : Math.round(slider.shown * 100) + "%"
                            size: Theme.textBody + 2
                            font.weight: Font.Medium
                            color: lightCard.on ? Theme.text : Theme.subtext0
                        }
                    }
                    M3Slider {
                        id: slider
                        Layout.fillWidth: true
                        value: lightCard.modelData.bri
                        off: !lightCard.on
                        // fill = the bulb's actual current colour
                        accent: lightCard.modelData.color
                        onAccent: Theme.crust
                        icon: lightCard.modelData.kind === "strip" ? "wb_iridescent" : "light"
                        offIcon: icon
                        invertIcon: true
                        onIconClicked: Hue.setLightOn(lightCard.modelData.id, !lightCard.on)
                        onMoved: v => {
                            Hue.busy[lightCard.modelData.id] = true;
                            if (!lightCard.sendTimer.running) lightCard.sendTimer.start();
                        }
                        onReleased: v => {
                            lightCard.sendTimer.stop();
                            delete Hue.busy[lightCard.modelData.id]; // drag over: allow the instant local update
                            Hue.setLightBrightness(lightCard.modelData.id, v);
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        // ---------- session: log out / restart / shut down ----------
        // Tap once to arm (lights up in its colour), tap again within 3 s to run. Otherwise it resets.
        RowLayout {
            id: sessionRow
            Layout.alignment: Qt.AlignRight
            spacing: 12
            property string armed: ""   // only one button armed at a time

            component PowerButton: Rectangle {
                id: pb
                property string key
                property string icon
                property string confirmText
                property color accent
                property var cmd: []
                // inline components can't see outer ids: state comes in, actions go out
                property string armedKey: ""
                signal arm(string key)
                signal disarmAll
                signal run(var cmd)
                readonly property bool armed: armedKey === key

                implicitHeight: Theme.touchTarget
                implicitWidth: armed ? pbRow.implicitWidth + 40 : Theme.touchTarget
                radius: armed ? Theme.radiusMedium : height / 2
                color: armed ? accent : Theme.surfaceHighest
                clip: true
                Behavior on implicitWidth { NumberAnimation { duration: Theme.durMedium; easing.type: Easing.OutCubic } }
                Behavior on radius { NumberAnimation { duration: Theme.durShort } }
                Behavior on color { ColorAnimation { duration: Theme.durShort } }

                Row {
                    id: pbRow
                    anchors.centerIn: parent
                    spacing: 8
                    Icon { text: pb.icon; size: 28; filled: true; color: pb.armed ? Theme.crust : Theme.text; anchors.verticalCenter: parent.verticalCenter }
                    Txt {
                        visible: pb.armed
                        text: pb.confirmText
                        size: Theme.textBody
                        font.weight: Font.DemiBold
                        color: Theme.crust
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                // 3-second countdown, draining along the bottom
                Rectangle {
                    id: countdown
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: parent.radius
                    anchors.bottomMargin: 6
                    height: 4
                    radius: 2
                    color: Qt.alpha(Theme.crust, 0.55)
                    visible: pb.armed
                    width: 0
                }
                NumberAnimation {
                    id: drain
                    target: countdown
                    property: "width"
                    from: pb.width - 2 * pb.radius
                    to: 0
                    duration: 3000
                }

                Timer {
                    id: disarm
                    interval: 3000
                    onTriggered: if (pb.armed) pb.disarmAll()
                }
                onArmedChanged: {
                    if (armed) { disarm.restart(); drain.restart(); }
                    else { disarm.stop(); drain.stop(); }
                }

                Pressable {
                    anchors.fill: parent
                    radius: pb.radius
                    stateColor: pb.armed ? Theme.crust : Theme.text
                    onClicked: {
                        if (pb.armed) {
                            pb.disarmAll();
                            pb.run(pb.cmd);
                        } else {
                            pb.arm(pb.key);
                        }
                    }
                }
            }

            PowerButton { key: "logout"; armedKey: sessionRow.armed; onArm: k => sessionRow.armed = k; onDisarmAll: sessionRow.armed = ""; onRun: c => { runner.command = c; runner.running = true; } icon: "logout"; confirmText: "Log out?"; accent: Theme.mauve; cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"] }
            PowerButton { key: "reboot"; armedKey: sessionRow.armed; onArm: k => sessionRow.armed = k; onDisarmAll: sessionRow.armed = ""; onRun: c => { runner.command = c; runner.running = true; } icon: "restart_alt"; confirmText: "Restart?"; accent: Theme.yellow; cmd: ["systemctl", "reboot"] }
            PowerButton { key: "poweroff"; armedKey: sessionRow.armed; onArm: k => sessionRow.armed = k; onDisarmAll: sessionRow.armed = ""; onRun: c => { runner.command = c; runner.running = true; } icon: "power_settings_new"; confirmText: "Shut down?"; accent: Theme.red; cmd: ["systemctl", "poweroff"] }
        }
    }

    Process { id: runner }

}
