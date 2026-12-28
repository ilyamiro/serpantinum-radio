import QtQuick
import Quickshell.Io
import qs as Shell
import qs.sdk
import "World.js" as World

PluginMain {
    id: root

    readonly property string api: "https://all.api.radio-browser.info/json/"
    readonly property var genres: ["pop", "rock", "electronic", "jazz", "classical", "hip hop", "chillout", "metal", "news"]
    readonly property bool allowed: plugin !== null && plugin.permissions.has("exec")
    readonly property bool online: plugin !== null && plugin.permissions.has("network")

    readonly property var station: plugin ? plugin.setting("station", null) : null
    readonly property var favourites: plugin ? plugin.setting("favourites", []) : []
    readonly property real volume: plugin ? plugin.setting("volume", 1) : 1
    readonly property var stream: plugin && plugin.audio ? Shell.Audio.apps.find(node => node.name === "radio-plugin") || null : null
    readonly property int position: station ? band.findIndex(one => one.id === station.id) : -1

    property string phase: "stopped"
    property string song: ""
    property string missing: ""
    property var player: null
    property double playingSince: 0
    property bool settled: false
    property bool popupShown: false

    property string tab: "popular"
    property string query: ""
    property string country: ""
    property var found: []
    property var band: []
    property bool loading: false
    property bool outdated: false
    property bool unreachable: false
    readonly property bool searching: query.trim() !== ""
    readonly property var shown: tab === "favourites" && !searching ? favourites : found

    function play(next, list) {
        if (list) band = list;
        plugin.setSetting("station", next);
        connect();
    }

    function connect() {
        stop();
        if (!station || !allowed || !online) return;
        phase = "connecting";
        player = playerComponent.createObject(root, {
            "command": ["bash", plugin.path + "/play.sh", station.url, JSON.stringify({
                "node.name": "radio-plugin",
                "application.name": plugin.name,
                "media.name": station.name
            })]
        });
        player.running = true;
    }

    function stop() {
        if (player) player.destroy();
        player = null;
        phase = "stopped";
        song = "";
        missing = "";
    }

    function toggle() {
        if (player) stop();
        else if (station) connect();
        else step(0);
    }

    function step(by) {
        if (band.length === 0) surprise();
        else play(band[position < 0 ? 0 : (position + by + band.length) % band.length]);
    }

    function surprise() {
        ask("stations/search?hidebroken=true&order=random&limit=40", list => {
            const stations = clean(list);
            unreachable = list === null;
            if (stations.length > 0) play(stations[0], stations);
        });
    }

    function loudness(value) {
        if (stream && stream.audio) stream.audio.volume = value;
    }

    function setVolume(value) {
        plugin.setSetting("volume", value);
        loudness(value);
    }

    function follow() {
        if (stream.audio.volumes.length === 0) return;
        const heard = stream.audio.volume;
        if (Math.abs(heard - volume) < 0.01) settled = true;
        else if (settled) plugin.setSetting("volume", heard);
        else loudness(volume);
    }

    function isFavourite(one) {
        return one !== null && favourites.some(other => other.id === one.id);
    }

    function toggleFavourite(one) {
        plugin.setSetting("favourites", isFavourite(one) ? favourites.filter(other => other.id !== one.id) : favourites.concat([one]));
    }

    function read(line) {
        const title = line.match(/Metadata update for StreamTitle: (.*)/);
        if (title) song = /^\{|\ufffd/.test(title[1]) ? "" : tidy(title[1]);
        else if (line.startsWith("Output #0")) {
            phase = "playing";
            playingSince = Date.now();
        } else if (line.startsWith("missing ")) missing = line.slice(8);
        else if (line.startsWith("Error opening input files")) plugin.log.warn(station.name + ": " + line);
    }

    function ended() {
        const lasted = phase === "playing" && Date.now() - playingSince > 10000;
        const program = missing;
        stop();
        if (lasted) connect();
        else {
            phase = "failed";
            missing = program;
        }
    }

    function ask(path, done) {
        plugin.fetch(api + path, { "headers": { "User-Agent": "serpantinum-radio/" + plugin.version } }, (status, text, json) => done(Array.isArray(json) ? json : null));
    }

    function load() {
        if (!online || (tab === "favourites" && !searching)) return;
        if (loading) {
            outdated = true;
            return;
        }
        loading = true;
        outdated = false;
        const filter = searching ? "&name=" + encodeURIComponent(query.trim()) : (tab === "popular" || tab === "globe" ? "" : "&tag=" + encodeURIComponent(tab));
        ask("stations/search?hidebroken=true&order=clickcount&reverse=true&limit=100" + (country === "" ? "" : "&countrycode=" + country) + filter, list => {
            loading = false;
            if (outdated) {
                load();
                return;
            }
            unreachable = list === null;
            found = clean(list);
            if (band.length === 0) band = station && !found.some(one => one.id === station.id) ? [station].concat(found) : found;
        });
    }

    function clean(list) {
        const names = new Set();
        return (list || []).map(one => ({
            "id": one.stationuuid,
            "name": tidy(one.name),
            "url": one.url_resolved || one.url,
            "logo": /^https?:/.test(one.favicon) ? one.favicon : "",
            "place": countryName(one.countrycode),
            "tags": one.tags.split(",").filter(tag => tag !== "").slice(0, 2).map(plain).join(", ")
        })).filter(one => {
            const key = one.name.toLowerCase();
            if (key === "" || !/^https?:/.test(one.url) || names.has(key)) return false;
            names.add(key);
            return true;
        });
    }

    function tidy(text) {
        return plain(text.replace(/[\s_]+/g, " ").replace(/^[-*~|.• ]+|[-*~|• ]+$/g, ""));
    }

    function plain(text) {
        return text.replace(/<|&(?=lt;)/g, "$&\u2060");
    }

    function countryName(code) {
        const found = World.countries.find(one => one.code === code);
        return found ? found.name : "";
    }

    function about(one) {
        return [one.place, one.tags].filter(part => part !== "").join(" · ");
    }

    function statusText() {
        if (!allowed || !online) return plugin.t("blocked", "Allow this plugin to run programs and use the internet in its settings");
        if (missing !== "") return plugin.t("missing", "Install {program} to listen").replace("{program}", missing);
        if (phase === "connecting") return plugin.t("connecting", "Tuning in");
        if (phase === "failed") return plugin.t("failed", "This station does not answer");
        if (phase === "playing" && song !== "") return song;
        if (phase === "stopped" && unreachable) return plugin.t("unreachable", "The list of stations could not be loaded");
        return station ? about(station) : plugin.t("welcome", "Turn the dial or pick a station");
    }

    onLoaded: {
        if (favourites.length === 0) return;
        tab = "favourites";
        band = favourites;
    }
    onStationChanged: if (!station) stop()
    onStreamChanged: settled = false
    onTabChanged: Qt.callLater(load)
    onQueryChanged: Qt.callLater(load)
    onCountryChanged: Qt.callLater(load)
    onOnlineChanged: if (!online) stop()
    onAllowedChanged: if (!allowed) stop()

    Connections {
        target: root.stream ? root.stream.audio : null

        function onVolumesChanged() {
            root.follow();
        }
    }

    Component {
        id: playerComponent

        Process {
            id: process

            stderr: SplitParser {
                onRead: line => {
                    if (root.player === process) root.read(line);
                }
            }
            onExited: if (root.player === process) root.ended()
        }
    }

    Ipc {
        function toggle() {
            root.toggle();
        }

        function next() {
            root.step(1);
        }

        function previous() {
            root.step(-1);
        }

        function surprise() {
            root.surprise();
        }

        function status(): string {
            return root.station ? root.station.name + ": " + root.statusText() : root.statusText();
        }
    }
}
