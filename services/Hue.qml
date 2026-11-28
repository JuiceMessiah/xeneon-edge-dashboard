pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Philips Hue control, hard-scoped to an allowlist of lights (local bridge API, no cloud).
//
// Scoping rules (enforced here, not in the UI):
//  - Lights are identified by their permanent hardware uniqueid from hue.json "allowedLights",
//    never by name. Other lights are read only to filter them out and are never exposed.
//  - The room ("grouped light") toggle is used only if a Room contains EXACTLY the allowlisted
//    lights; otherwise the toggle switches the allowlisted lights individually.
//  - A scene is shown/recallable only if it belongs to that room and every light it recalls is
//    allowlisted. Scenes in the room that touch other lights are shown disabled with a warning.
//  - Every write goes through guardedPut(), which re-checks the target and logs + rejects
//    anything outside the allowlist.
Singleton {
    id: root

    property string bridge: ""
    property string key: ""
    property var allowedUids: []         // hardware uniqueids from hue.json

    property var allowedIds: []          // bridge light ids resolved from the uniqueids
    property string roomId: ""           // room group whose lights == allowlist exactly
    property string roomName: "Bedroom"
    property bool anyOn: false
    property bool allOn: false
    property var lights: []              // [{ id, name, on, bri (0..1), reachable, color }]
    property var scenes: []              // [{ id, name, colors: [..], safe: bool }]
    property string activeScene: ""
    property bool connected: false
    property string error: ""
    property var warnings: []

    property var busy: ({})              // light ids being dragged: polls don't overwrite them
    property var sceneColors: ({})       // scene id -> [colors] (fetched once per scene)

    readonly property string base: bridge && key ? `http://${bridge}/api/${key}` : ""

    FileView {
        path: Quickshell.shellPath("hue.json")
        onLoaded: {
            try {
                const c = JSON.parse(text());
                root.bridge = c.bridge;
                root.key = c.key;
                root.allowedUids = Object.keys(c.allowedLights || {});
                if (!root.allowedUids.length)
                    root.error = "No allowed lights configured";
                root.refresh();
            } catch (e) {
                root.error = "hue.json unreadable";
            }
        }
    }

    function request(method, path, body, cb) {
        const xhr = new XMLHttpRequest();
        xhr.open(method, root.base + path);
        xhr.timeout = 4000;
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (xhr.status === 200) {
                root.connected = true;
                let data = null;
                try { data = JSON.parse(xhr.responseText); } catch (e) {}
                if (cb) cb(data);
            } else {
                root.connected = false;
                root.error = "Bridge unreachable";
            }
        };
        xhr.send(body === undefined ? null : JSON.stringify(body));
    }

    function sameSet(a, b) {
        return a.length === b.length && a.every(x => b.indexOf(x) !== -1);
    }
    function isAllowed(lid) {
        return root.allowedIds.indexOf(lid) !== -1;
    }

    // ---- the guard: every write passes through here ----
    function guardedPut(path, body) {
        const l = path.match(/^\/lights\/([^/]+)\/state$/);
        const g = path.match(/^\/groups\/([^/]+)\/action$/);
        let ok = false;
        if (l)
            ok = isAllowed(l[1]);
        else if (g && root.roomId !== "" && g[1] === root.roomId) {
            // group writes: plain on/off of the exact-allowlist room, or recall of a safe scene
            if (body.scene !== undefined)
                ok = root.scenes.some(s => s.id === body.scene && s.safe);
            else
                ok = Object.keys(body).every(k => k === "on");
        }
        if (!ok) {
            console.warn("Hue: BLOCKED write outside allowlist:", path, JSON.stringify(body));
            return;
        }
        request("PUT", path, body, () => { refreshTimer.restart(); confirmTimer.restart(); });
    }

    function refresh() {
        if (!root.base || !root.allowedUids.length) return;
        request("GET", "/lights", null, all => {
            if (!all) return;
            // resolve allowlisted hardware ids -> bridge light ids
            const ids = Object.keys(all).filter(lid => root.allowedUids.indexOf(all[lid].uniqueid) !== -1);
            root.allowedIds = ids;
            const missing = root.allowedUids.length - ids.length;
            const warn = [];
            if (missing > 0) warn.push(missing + " allowed light(s) not found on the bridge");

            const next = ids.map(lid => {
                const L = all[lid], s = L.state;
                const prev = root.lights.find(x => x.id === lid);
                return {
                    id: lid,
                    name: L.name,
                    kind: /strip/i.test(L.productname || L.type || "") ? "strip" : "lamp",
                    on: s.on,
                    bri: root.busy[lid] && prev ? prev.bri : (s.bri || 0) / 254,
                    reachable: s.reachable !== false,
                    color: String(root.lightColour(s))
                };
            }).sort((a, b) => a.name.localeCompare(b.name));
            // only replace the model when something changed (keeps sliders alive mid-drag)
            if (JSON.stringify(next) !== JSON.stringify(root.lights)) root.lights = next;
            root.anyOn = root.lights.some(x => x.on);
            root.allOn = root.lights.length > 0 && root.lights.every(x => x.on);

            request("GET", "/groups", null, groups => {
                if (!groups) return;
                const rooms = Object.keys(groups).filter(gid => groups[gid].type === "Room" && sameSet(groups[gid].lights, ids));
                root.roomId = rooms.length === 1 ? rooms[0] : "";
                if (root.roomId) root.roomName = groups[root.roomId].name.replace(/^.*-\s*/, "") || "Bedroom";
                else warn.push("No room with exactly these lights: toggling lights individually");

                request("GET", "/scenes", null, sc => {
                    if (!sc) return;
                    const list = [];
                    for (const sid of Object.keys(sc)) {
                        const s = sc[sid];
                        if (!root.roomId || s.group !== root.roomId) continue;
                        const safe = (s.lights || []).length > 0 && s.lights.every(lid => root.isAllowed(lid));
                        if (!safe) warn.push(`Scene "${s.name}" includes other lights: disabled`);
                        list.push({ id: sid, name: s.name, safe: safe, colors: root.sceneColors[sid] || [] });
                        if (!root.sceneColors[sid]) root.fetchSceneColors(sid);
                    }
                    root.scenes = list.sort((a, b) => a.name.localeCompare(b.name));
                    root.warnings = warn;
                    root.error = "";
                });
            });
        });
    }

    // read a scene's stored light states once, to draw its palette
    function fetchSceneColors(sid) {
        request("GET", `/scenes/${sid}`, null, d => {
            if (!d || !d.lightstates) return;
            const cols = Object.keys(d.lightstates).filter(lid => isAllowed(lid)).map(lid => {
                const st = d.lightstates[lid];
                const c = root.lightColour(st);
                const k = 0.45 + 0.55 * ((st.bri || 254) / 254); // dimmer scenes read darker
                return Qt.rgba(c.r * k, c.g * k, c.b * k, 1);
            });
            const m = Object.assign({}, root.sceneColors);
            m[sid] = cols;
            root.sceneColors = m;
            root.scenes = root.scenes.map(s => s.id === sid ? Object.assign({}, s, { colors: cols }) : s);
        });
    }

    // approximate sRGB of a Hue light state (xy or colour temperature)
    function lightColour(s) {
        if (s.xy && (s.colormode === undefined || s.colormode === "xy" || s.colormode === "hs" || s.ct === undefined)) {
            const x = s.xy[0], y = Math.max(0.0001, s.xy[1]);
            const Y = 1, X = (Y / y) * x, Z = (Y / y) * (1 - x - y);
            let r = X * 1.656492 - Y * 0.354851 - Z * 0.255038;
            let g = -X * 0.707196 + Y * 1.655397 + Z * 0.036152;
            let b = X * 0.051713 - Y * 0.121364 + Z * 1.011530;
            const m = Math.max(r, g, b, 1e-6);
            const gam = v => { v = Math.max(0, v / m); return v <= 0.0031308 ? 12.92 * v : 1.055 * Math.pow(v, 1 / 2.4) - 0.055; };
            return Qt.rgba(gam(r), gam(g), gam(b), 1);
        }
        if (s.ct) {
            const t = Math.max(0, Math.min(1, (s.ct - 153) / (500 - 153)));
            return Qt.rgba(1, 0.95 - 0.27 * t, 0.9 - 0.6 * t, 1);
        }
        return Theme.yellow;
    }

    // ---- actions ----
    function setRoomOn(on) {
        root.anyOn = on;
        root.activeScene = "";
        if (root.roomId)
            guardedPut(`/groups/${root.roomId}/action`, { on: on });
        else
            for (const lid of root.allowedIds) guardedPut(`/lights/${lid}/state`, { on: on });
    }
    // optimistic local update so the UI responds instantly (the next poll confirms)
    function patchLight(lid, patch) {
        if (!isAllowed(lid)) return;
        root.lights = root.lights.map(l => l.id === lid ? Object.assign({}, l, patch) : l);
        root.anyOn = root.lights.some(x => x.on);
        root.allOn = root.lights.length > 0 && root.lights.every(x => x.on);
    }
    function setLightOn(lid, on) {
        root.activeScene = "";
        patchLight(lid, { on: on });
        guardedPut(`/lights/${lid}/state`, { on: on });
    }
    function setLightBrightness(lid, v) {
        root.activeScene = "";
        const bri = Math.round(v * 254);
        if (!root.busy[lid]) patchLight(lid, bri < 1 ? { on: false } : { on: true, bri: v }); // not mid-drag
        guardedPut(`/lights/${lid}/state`, bri < 1 ? { on: false } : { on: true, bri: Math.max(1, bri) });
    }
    function recallScene(sid) {
        const s = root.scenes.find(x => x.id === sid);
        if (!s || !s.safe) return;
        root.activeScene = sid;
        guardedPut(`/groups/${root.roomId}/action`, { scene: sid });
    }

    // re-read shortly after a write, so the UI confirms the bridge's real state quickly
    Timer {
        id: confirmTimer
        interval: 400
        onTriggered: root.refresh()
    }
    Timer {
        id: refreshTimer
        interval: 2000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
