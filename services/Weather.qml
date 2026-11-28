pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Current weather from Open-Meteo (free, no account). Only the configured coordinates are sent.
// Location comes from config.json ("weather": { "city", "latitude", "longitude" }).
Singleton {
    id: root

    property string city: ""
    property real latitude: NaN
    property real longitude: NaN

    FileView {
        path: Quickshell.shellPath("config.json")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const w = JSON.parse(text()).weather || {};
                root.city = w.city || "";
                root.latitude = Number(w.latitude);
                root.longitude = Number(w.longitude);
                root.refresh();
            } catch (e) {
                root.ok = false;
            }
        }
    }

    property real temp: NaN
    property real feelsLike: NaN
    property real high: NaN
    property real low: NaN
    property int code: -1
    property bool isDay: true
    property bool ok: false

    // WMO weather code -> [Material Symbol, label]
    readonly property var info: {
        const c = root.code, d = root.isDay;
        if (c === 0) return [d ? "clear_day" : "bedtime", "Clear"];
        if (c === 1 || c === 2) return [d ? "partly_cloudy_day" : "partly_cloudy_night", c === 1 ? "Mostly clear" : "Partly cloudy"];
        if (c === 3) return ["cloud", "Overcast"];
        if (c === 45 || c === 48) return ["foggy", "Fog"];
        if (c >= 51 && c <= 57) return ["rainy_light", "Drizzle"];
        if (c >= 61 && c <= 67) return ["rainy", "Rain"];
        if (c >= 71 && c <= 77) return ["weather_snowy", "Snow"];
        if (c >= 80 && c <= 82) return ["rainy_heavy", "Showers"];
        if (c === 85 || c === 86) return ["weather_snowy", "Snow showers"];
        if (c >= 95) return ["thunderstorm", "Thunderstorm"];
        return ["cloud", "—"];
    }

    function refresh() {
        if (!isFinite(root.latitude) || !isFinite(root.longitude)) { root.ok = false; return; }
        const url = "https://api.open-meteo.com/v1/forecast"
            + `?latitude=${root.latitude}&longitude=${root.longitude}`
            + "&current=temperature_2m,apparent_temperature,weather_code,is_day"
            + "&daily=temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=1";
        const xhr = new XMLHttpRequest();
        xhr.open("GET", url);
        xhr.timeout = 10000;
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (xhr.status !== 200) { retry.start(); return; }
            try {
                const j = JSON.parse(xhr.responseText);
                root.temp = j.current.temperature_2m;
                root.feelsLike = j.current.apparent_temperature;
                root.code = j.current.weather_code;
                root.isDay = j.current.is_day === 1;
                root.high = j.daily.temperature_2m_max[0];
                root.low = j.daily.temperature_2m_min[0];
                root.ok = true;
            } catch (e) { retry.start(); }
        };
        xhr.send();
    }

    Timer { interval: 15 * 60 * 1000; running: true; repeat: true; onTriggered: root.refresh() }
    Timer { id: retry; interval: 60 * 1000; onTriggered: root.refresh() }
}
