pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Full artist lists from the Spicetify extension (Spotify's MPRIS only has the first artist).
Singleton {
    id: root

    property var byId: ({})   // spotify track id -> [artists]

    // "spotify:track:ID" or "https://open.spotify.com/track/ID" -> ID
    function trackId(s) {
        const m = String(s || "").match(/track[:/]([A-Za-z0-9]{10,})/);
        return m ? m[1] : "";
    }

    // Best artist line for an MPRIS player: Spicetify data > MPRIS list > "(feat. X)" in the title
    function artistsFor(player) {
        if (!player) return "";
        const id = trackId(player.metadata?.["xesam:url"] ?? player.metadata?.["mpris:trackid"]);
        if (id && root.byId[id]?.length) return root.byId[id].join(", ");
        const list = player.metadata?.["xesam:artist"];
        let names = Array.isArray(list) ? list.slice() : (player.trackArtist ? [player.trackArtist] : []);
        const feat = (player.trackTitle || "").match(/\((?:feat\.?|ft\.?|with)\s+([^)]+)\)/i);
        if (feat) {
            for (const n of feat[1].split(/,|&| and /i).map(x => x.trim()).filter(Boolean))
                if (!names.some(x => x.toLowerCase() === n.toLowerCase())) names.push(n);
        }
        return names.join(", ");
    }

    Process {
        id: proc
        running: true
        command: ["python3", "-I", Quickshell.shellPath("scripts/nowplaying.py")]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const d = JSON.parse(line);
                    const id = root.trackId(d.uri);
                    if (!id || !Array.isArray(d.artists)) return;
                    const m = Object.assign({}, root.byId);
                    m[id] = d.artists;
                    const keys = Object.keys(m);
                    if (keys.length > 200) delete m[keys[0]]; // keep it small
                    root.byId = m;
                } catch (e) {}
            }
        }
        onExited: restart.start()
    }
    Timer { id: restart; interval: 5000; onTriggered: proc.running = true }
}
