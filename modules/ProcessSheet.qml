import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services

// Full-height process sheet over the left column. Opened by tapping the CPU (sorted by CPU)
// or RAM card (sorted by memory). Grouped by executable; tap a group to expand it, each
// process then offers "End" (SIGTERM) behind a confirmation. Closes after 30 s untouched.
Rectangle {
    id: root

    property var pending: null      // { pid, name } awaiting confirmation

    function open(mode) {
        Procs.sortMode = mode;
        Procs.expanded = ({});
        visible = true;
        list.positionViewAtBeginning();
        touch();
    }
    function close() {
        visible = false;
        pending = null;
    }
    function touch() { idle.restart(); }

    visible: false
    radius: Theme.radiusLarge
    color: Theme.mantle // opaque: nothing from the column should show through
    border.width: 1
    border.color: Qt.alpha(Theme.text, 0.08)

    Timer {
        id: idle
        interval: 30000
        onTriggered: root.close()
    }

    MouseArea { anchors.fill: parent; onPressed: root.touch() } // swallow taps behind

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            ColumnLayout {
                spacing: 0
                Txt { text: "Processes"; size: 30; font.weight: Font.DemiBold }
                Txt { text: Procs.total + " running  ·  " + Procs.groups.length + " programs"; size: Theme.textSecondary; color: Theme.subtext0 }
            }
            Item { Layout.fillWidth: true }
            IconButton { icon: "close"; iconSize: 32; Layout.alignment: Qt.AlignRight; onClicked: root.close() }
        }

        // sort chips (one selection style: Mauve filled)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Chip { label: "Memory"; icon: "memory_alt"; selected: Procs.sortMode === "mem"; onClicked: { Procs.sortMode = "mem"; list.positionViewAtBeginning(); root.touch(); } }
            Chip { label: "CPU"; icon: "speed"; selected: Procs.sortMode === "cpu"; onClicked: { Procs.sortMode = "cpu"; list.positionViewAtBeginning(); root.touch(); } }
            Chip { label: "Name"; icon: "sort_by_alpha"; selected: Procs.sortMode === "name"; onClicked: { Procs.sortMode = "name"; list.positionViewAtBeginning(); root.touch(); } }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: Procs.sorted
            boundsBehavior: Flickable.StopAtBounds
            flickDeceleration: 2500
            onMovementStarted: root.touch()

            delegate: Column {
                id: grp
                required property var modelData
                readonly property bool open: !!Procs.expanded[modelData.name]
                width: ListView.view.width
                spacing: 4

                Rectangle {
                    width: parent.width
                    height: Theme.touchTarget
                    radius: Theme.radiusMedium
                    color: grp.open ? Theme.surfaceHighest : Theme.surfaceHigh

                    // inline ranking bar for the active sort column
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        radius: parent.radius
                        visible: Procs.sortMode !== "name"
                        width: parent.width * (Procs.sortMode === "cpu" ? grp.modelData.cpu / Procs.maxCpu : grp.modelData.mem / Procs.maxMem)
                        color: Qt.alpha(Procs.sortMode === "cpu" ? Theme.mauve : Theme.mauve, 0.16)
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 10
                        Icon { text: grp.open ? "expand_less" : "expand_more"; size: 26; color: Theme.subtext0 }
                        Txt { Layout.fillWidth: true; text: grp.modelData.name; size: Theme.textBody; font.weight: Font.Medium }
                        Rectangle {
                            visible: grp.modelData.count > 1
                            implicitWidth: cnt.implicitWidth + 16
                            implicitHeight: 30
                            radius: 15
                            color: Theme.surfaceHighest
                            Txt { id: cnt; anchors.centerIn: parent; text: "×" + grp.modelData.count; size: 16; color: Theme.subtext1 }
                        }
                        Txt {
                            text: Stats.formatBytes(grp.modelData.mem)
                            size: Theme.textSecondary
                            color: Procs.sortMode === "mem" ? Theme.text : Theme.subtext0
                            font.weight: Procs.sortMode === "mem" ? Font.Medium : Font.Normal
                            Layout.preferredWidth: 92
                            horizontalAlignment: Text.AlignRight
                        }
                        Txt {
                            text: grp.modelData.cpu.toFixed(1) + "%"
                            size: Theme.textSecondary
                            color: grp.modelData.cpu >= 25 ? Theme.peach : Procs.sortMode === "cpu" ? Theme.text : Theme.subtext0
                            font.weight: Procs.sortMode === "cpu" ? Font.Medium : Font.Normal
                            Layout.preferredWidth: 72
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                    Pressable {
                        anchors.fill: parent
                        radius: parent.radius
                        onClicked: { Procs.toggleExpanded(grp.modelData.name); root.touch(); }
                    }
                }

                // expanded: individual processes with PID and End
                Repeater {
                    model: grp.open ? grp.modelData.members : []
                    delegate: Rectangle {
                        id: mem
                        required property var modelData
                        width: grp.width - 24
                        x: 24
                        height: Theme.touchTarget
                        radius: Theme.radiusMedium
                        color: Theme.surface
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 8
                            spacing: 10
                            Txt { text: mem.modelData.pid; size: Theme.textSecondary; color: Theme.overlay1; font.family: "JetBrainsMono Nerd Font"; Layout.preferredWidth: 84 }
                            Txt { Layout.fillWidth: true; text: mem.modelData.comm; size: Theme.textSecondary; color: Theme.subtext1 }
                            Txt { text: Stats.formatBytes(mem.modelData.mem); size: Theme.textSecondary; color: Theme.subtext0; Layout.preferredWidth: 86; horizontalAlignment: Text.AlignRight }
                            Txt { text: mem.modelData.cpu.toFixed(1) + "%"; size: Theme.textSecondary; color: Theme.subtext0; Layout.preferredWidth: 64; horizontalAlignment: Text.AlignRight }
                            Rectangle {
                                implicitWidth: endRow.implicitWidth + 24
                                implicitHeight: 52
                                radius: 26
                                color: Qt.alpha(Theme.red, 0.16)
                                Row {
                                    id: endRow
                                    anchors.centerIn: parent
                                    spacing: 4
                                    Icon { text: "close"; size: 22; color: Theme.red; anchors.verticalCenter: parent.verticalCenter }
                                    Txt { text: "End"; size: Theme.textSecondary; font.weight: Font.Medium; color: Theme.red; anchors.verticalCenter: parent.verticalCenter }
                                }
                                Pressable {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    stateColor: Theme.red
                                    onClicked: { root.pending = { pid: mem.modelData.pid, name: grp.modelData.name }; root.touch(); }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- confirmation (never kill on a single touch) ----
    Rectangle {
        anchors.fill: parent
        visible: root.pending !== null
        radius: root.radius
        color: Qt.alpha(Theme.crust, 0.85)
        MouseArea { anchors.fill: parent }

        Card {
            anchors.centerIn: parent
            width: parent.width - 48
            height: 250
            color: Theme.base
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 10
                Txt { text: "End " + (root.pending?.name ?? "") + "?"; size: 28; font.weight: Font.DemiBold; Layout.fillWidth: true }
                Txt {
                    Layout.fillWidth: true
                    text: "PID " + (root.pending?.pid ?? "") + " will be asked to quit (SIGTERM). Unsaved work in it may be lost."
                    size: Theme.textSecondary
                    color: Theme.subtext0
                    wrapMode: Text.WordWrap
                    elide: Text.ElideNone
                }
                Item { Layout.fillHeight: true }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    Item { Layout.fillWidth: true }
                    Chip { label: "Cancel"; onClicked: { root.pending = null; root.touch(); } }
                    Rectangle {
                        implicitHeight: Theme.touchTarget
                        implicitWidth: 140
                        radius: height / 2
                        color: Theme.red
                        Txt { anchors.centerIn: parent; text: "End process"; size: Theme.textBody; font.weight: Font.Medium; color: Theme.crust }
                        Pressable {
                            anchors.fill: parent
                            radius: parent.radius
                            stateColor: Theme.crust
                            onClicked: { Procs.terminate(root.pending.pid); root.pending = null; root.touch(); }
                        }
                    }
                }
            }
        }
    }
}
