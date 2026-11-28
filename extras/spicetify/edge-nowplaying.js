// edge-nowplaying.js
// Sends the current track's full artist list to the Xeneon Edge dashboard
// (http://127.0.0.1:47836, local only). Spotify's MPRIS interface only exposes the
// first artist, so featured artists/collaborators would otherwise be missing.

(function edgeNowPlaying() {
    if (!(window.Spicetify && Spicetify.Player && Spicetify.Player.addEventListener)) {
        setTimeout(edgeNowPlaying, 500);
        return;
    }

    let lastSent = "";

    function send(force) {
        const item = Spicetify.Player.data && Spicetify.Player.data.item;
        if (!item) return;
        const payload = JSON.stringify({
            uri: item.uri,
            title: item.name,
            artists: (item.artists || []).map(a => a.name).filter(Boolean),
        });
        if (!force && payload === lastSent) return;
        lastSent = payload;
        // text/plain + no-cors = a "simple" request (no preflight); we don't need the response
        fetch("http://127.0.0.1:47836/nowplaying", {
            method: "POST",
            mode: "no-cors",
            headers: { "Content-Type": "text/plain" },
            body: payload,
        }).catch(() => {});
    }

    Spicetify.Player.addEventListener("songchange", () => send(true));
    // re-send now and then, so a dashboard restart picks up the current track
    setInterval(() => send(true), 15000);
    send(true);
})();
