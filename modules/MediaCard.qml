import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell
import qs.components
import qs.services

// Centre column: one media card. Disc (+ ambient visualizer) and track info on top,
// full-width progress, transport row, then the audio device controls.
Card {
    id: root

    // ---- player selection: manual pick (player chip) or auto (playing > Spotify > first) ----
    readonly property var players: Mpris.players.values
    property string pinnedIdentity: ""
    readonly property MprisPlayer player: players.find(p => p.identity === pinnedIdentity)
        ?? players.find(p => p.isPlaying)
        ?? players.find(p => (p.identity || "").toLowerCase().includes("spotify"))
        ?? players[0] ?? null
    readonly property bool playing: player?.isPlaying ?? false     // single source of truth
    readonly property real length: player?.length ?? 0
    // some players (browsers, streams) report no/odd lengths: then show an empty, flat bar
    readonly property bool hasLength: length > 1 && (player?.position ?? 0) <= length + 1

    function cyclePlayer() {
        if (players.length < 2) return;
        const i = players.indexOf(player);
        pinnedIdentity = players[(i + 1) % players.length].identity;
    }
    function fmt(s) {
        if (!isFinite(s) || s < 0) s = 0;
        s = Math.floor(s);
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    // MPRIS only pushes position on change; poll it every frame while playing for a smooth bar
    FrameAnimation {
        running: root.playing
        onTriggered: root.player?.positionChanged()
    }

    clip: true

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 16

        // ---------- top: disc + track info ----------
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 360
            spacing: 32

            Item {
                id: discBox
                Layout.preferredWidth: 360
                Layout.preferredHeight: 360

                Visualizer {
                    // ambient: radiates from behind the disc, low opacity
                    anchors.centerIn: parent
                    width: 360
                    height: 360
                    z: -1
                    active: root.playing
                    innerRadius: disc.width / 2 + 8
                    maxLength: 360 / 2 - disc.width / 2 - 8
                }
                Disc {
                    id: disc
                    anchors.centerIn: parent
                    width: 284
                    height: 284
                    source: root.player?.trackArtUrl ?? ""
                    spinning: root.playing
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Item { Layout.fillWidth: true }
                    // per-app volume mixer
                    Chip { icon: "tune"; label: "Mixer"; onClicked: mixer.visible = true }
                    // player chip: tap to switch MPRIS player
                    Rectangle {
                        visible: !!root.player
                        implicitHeight: Theme.touchTarget
                        implicitWidth: chipRow.implicitWidth + 36
                        radius: height / 2
                        color: Theme.surfaceHigh
                        Row {
                            id: chipRow
                            anchors.centerIn: parent
                            spacing: 8
                            Icon { text: "music_note"; size: 24; filled: true; color: Theme.mauve; anchors.verticalCenter: parent.verticalCenter }
                            Txt { text: root.player?.identity ?? ""; size: Theme.textSecondary; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
                            Icon { visible: root.players.length > 1; text: "swap_horiz"; size: 24; color: Theme.subtext0; anchors.verticalCenter: parent.verticalCenter }
                        }
                        Pressable { anchors.fill: parent; radius: parent.radius; onClicked: root.cyclePlayer() }
                    }
                }

                Item { Layout.fillHeight: true }

                Txt {
                    Layout.fillWidth: true
                    text: root.player?.trackTitle || "Nothing playing"
                    size: 46
                    font.weight: Font.DemiBold
                }
                Txt {
                    Layout.fillWidth: true
                    // all artists incl. featured (Spicetify data > MPRIS list > "feat." in title)
                    text: NowPlaying.artistsFor(root.player) || (root.player ? "" : "Start something in Spotify")
                    size: 26
                    color: Theme.subtext1
                }
                Item { Layout.fillHeight: true }
            }
        }

        // ---------- progress ----------
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            WavyProgress {
                Layout.fillWidth: true
                progress: root.hasLength ? (root.player?.position ?? 0) / root.length : 0
                playing: root.playing
                seekable: root.hasLength && (root.player?.canSeek ?? false)
                onSeekRequested: f => { if (root.player && root.length > 0) root.player.position = f * root.length; }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                Txt { text: root.fmt(root.player?.position ?? 0); size: Theme.textSecondary; color: Theme.subtext0 }
                Item { Layout.fillWidth: true }
                Txt { text: root.hasLength ? "-" + root.fmt(Math.max(0, root.length - (root.player?.position ?? 0))) : "--:--"; size: Theme.textSecondary; color: Theme.subtext0 }
            }
        }

        // ---------- transport (the only centred row) ----------
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 22

            IconButton {
                icon: "shuffle"
                iconSize: 30
                variant: "standard"
                selected: root.player?.shuffle ?? false
                enabled_: root.player?.shuffleSupported ?? false
                onClicked: root.player.shuffle = !root.player.shuffle
            }
            IconButton {
                icon: "skip_previous"
                iconSize: 40
                implicitWidth: 84
                implicitHeight: 72
                enabled_: root.player?.canGoPrevious ?? false
                onClicked: root.player.previous()
            }
            IconButton {
                // M3 expressive: the play button morphs (round <-> squircle) with state
                icon: root.playing ? "pause" : "play_arrow"
                iconSize: 48
                variant: "filled"
                implicitWidth: 128
                implicitHeight: Theme.touchPrimary
                radius: root.playing ? Theme.radiusLarge : height / 2
                enabled_: root.player?.canTogglePlaying ?? false
                onClicked: root.player.togglePlaying()
            }
            IconButton {
                icon: "skip_next"
                iconSize: 40
                implicitWidth: 84
                implicitHeight: 72
                enabled_: root.player?.canGoNext ?? false
                onClicked: root.player.next()
            }
            IconButton {
                readonly property int loop: root.player?.loopState ?? MprisLoopState.None
                icon: loop === MprisLoopState.Track ? "repeat_one" : "repeat"
                iconSize: 30
                variant: "standard"
                selected: loop !== MprisLoopState.None
                enabled_: root.player?.loopSupported ?? false
                onClicked: root.player.loopState = loop === MprisLoopState.None ? MprisLoopState.Playlist
                    : loop === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
            }
        }

        Item { Layout.fillHeight: true }
    }

    // ---------- per-app volume mixer sheet ----------
    Rectangle {
        id: mixer
        // app playback only (PipeWire media.class "Stream/Output/Audio"; excludes capture streams
        // like the visualizers), grouped so each app is one row controlling all of its streams
        // track every audio stream so PipeWire properties get populated, then keep playback only
        readonly property var candidates: Pipewire.nodes.values.filter(n => n.isStream && n.audio)
        readonly property var streams: candidates.filter(n => (n.properties?.["media.class"] ?? "") === "Stream/Output/Audio")
        readonly property var apps: {
            const g = {};
            for (const n of streams) {
                const p = n.properties ?? {};
                const name = p["application.name"] || p["node.name"] || n.name || "App";
                if (!g[name]) g[name] = { name: name, media: p["media.name"] || "", nodes: [], icons: [] };
                g[name].nodes.push(n);
                for (const c of [p["application.icon-name"], (p["application.process.binary"] || "").replace(/-bin$/, ""), name.toLowerCase(), name.toLowerCase() + "-browser"])
                    if (c && g[name].icons.indexOf(c) === -1) g[name].icons.push(c);
            }
            return Object.values(g).sort((a, b) => a.name.localeCompare(b.name));
        }

        anchors.fill: parent
        visible: false
        radius: root.radius
        color: Theme.mantle
        z: 10
        onVisibleChanged: if (visible) idle.restart()

        PwObjectTracker { objects: mixer.visible ? mixer.candidates : [] }
        Timer { id: idle; interval: 30000; onTriggered: mixer.visible = false }
        MouseArea { anchors.fill: parent; onPressed: idle.restart() } // swallow taps behind

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 14
            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    spacing: 0
                    Txt { text: "Mixer"; size: 30; font.weight: Font.DemiBold }
                    Txt { text: mixer.apps.length ? mixer.apps.length + " app" + (mixer.apps.length > 1 ? "s" : "") + " with audio" : "No apps are playing audio"; size: Theme.textSecondary; color: Theme.subtext0 }
                }
                Item { Layout.fillWidth: true }
                IconButton { icon: "close"; iconSize: 32; onClicked: mixer.visible = false }
            }

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 12
                model: mixer.apps
                boundsBehavior: Flickable.StopAtBounds
                onMovementStarted: idle.restart()

                delegate: Rectangle {
                    id: st
                    required property var modelData
                    readonly property var nodes: modelData.nodes
                    readonly property var lead: nodes[0]
                    readonly property bool muted: nodes.every(n => n.audio?.muted)
                    readonly property string iconSrc: {
                        for (const c of modelData.icons) {
                            const path = Quickshell.iconPath(c, true);
                            if (path) return path;
                        }
                        return "";
                    }
                    width: ListView.view.width
                    height: 92
                    radius: Theme.radiusLarge
                    color: Theme.surfaceHigh

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 16
                        Rectangle {
                            Layout.preferredWidth: 56
                            Layout.preferredHeight: 56
                            radius: 18
                            color: Theme.surfaceHighest
                            Image {
                                id: appIcon
                                anchors.centerIn: parent
                                width: 36; height: 36
                                source: st.iconSrc
                                sourceSize: Qt.size(72, 72)
                                visible: status === Image.Ready
                            }
                            Icon { anchors.centerIn: parent; visible: !appIcon.visible; text: "graphic_eq"; size: 30; color: Theme.mauve }
                        }
                        // fixed-width label column (a nested layout with fill children would
                        // otherwise claim the slider's space)
                        Item {
                            Layout.preferredWidth: 250
                            Layout.fillHeight: true
                            Column {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                Txt { width: parent.width; text: st.modelData.name; size: Theme.textBody + 2; font.weight: Font.Medium }
                                Txt { width: parent.width; visible: text !== "" && text !== st.modelData.name; text: st.modelData.media; size: Theme.textSecondary; color: Theme.subtext0 }
                            }
                        }
                        M3Slider {
                            id: vol
                            Layout.fillWidth: true
                            value: st.lead?.audio?.volume ?? 0
                            accent: st.muted ? Theme.overlay0 : Theme.mauve
                            icon: st.muted ? "volume_off" : (value < 0.34 ? "volume_mute" : value < 0.67 ? "volume_down" : "volume_up")
                            onMoved: v => { idle.restart(); for (const n of st.nodes) if (n.audio) n.audio.volume = v; }
                            onIconClicked: { idle.restart(); const m = !st.muted; for (const n of st.nodes) if (n.audio) n.audio.muted = m; }
                            Txt {
                                anchors.right: parent.right
                                anchors.rightMargin: 16
                                anchors.verticalCenter: parent.verticalCenter
                                text: st.muted ? "Muted" : Math.round(vol.shown * 100) + "%"
                                size: Theme.textSecondary
                                font.weight: Font.Medium
                                color: vol.px > vol.width - width - 24 ? Theme.onPrimary : Theme.subtext1
                            }
                        }
                    }
                }
            }
        }
    }
}
