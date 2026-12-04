import QtQuick
import qs.services.music

MusicProvider {
    id: root

    property string serverUrl: ""
    property string username: ""
    property string password: ""
    property var songShelf: []
    property int generation: 0
    property int pendingCount: 0

    providerId: "navidrome"
    displayName: "Navidrome"

    onEnabledChanged: if (!enabled)
        disconnect()
    onServerUrlChanged: if (connected)
        disconnect()
    onUsernameChanged: if (connected)
        disconnect()

    function baseUrl() {
        const value = String(serverUrl || "").trim().replace(/\/+$/, "");
        if (value.length > 512 || !/^https?:\/\/[^/?#@]+(?:\/[^?#]*)?$/i.test(value))
            return "";
        return value.replace(/\/rest$/i, "");
    }

    function apiUrl(endpoint, params) {
        const base = baseUrl();
        if (!enabled || !base || !username || !password)
            return "";
        const salt = Qt.md5(String(Date.now()) + String(Math.random())).slice(0, 16);
        const credentials = {
            u: username,
            t: Qt.md5(password + salt),
            s: salt,
            v: "1.16.1",
            c: "quickshell",
            f: "json"
        };
        const query = Object.assign(credentials, params || {});
        return base + "/rest/" + endpoint + ".view?" + Object.keys(query).map(key => encodeURIComponent(key) + "=" + encodeURIComponent(String(query[key]))).join("&");
    }

    function asArray(value) {
        return Array.isArray(value) ? value : value ? [value] : [];
    }

    function trackRecord(song) {
        const coverId = String(song.coverArt || song.albumId || "");
        return {
            id: String(song.id || ""),
            providerId: providerId,
            title: String(song.title || "Untitled").slice(0, 160),
            artist: String(song.artist || "").slice(0, 120),
            album: String(song.album || "").slice(0, 120),
            duration: Math.max(0, Number(song.duration) || 0),
            artworkUrl: coverId ? apiUrl("getCoverArt", {
                id: coverId,
                size: 320
            }) : ""
        };
    }

    function request(endpoint, params, onSuccess, onFinished) {
        const url = apiUrl(endpoint, params);
        if (!url)
            return false;
        const requestGeneration = generation;
        const xhr = new XMLHttpRequest();
        let settled = false;
        const finish = () => {
            if (settled)
                return;
            settled = true;
            if (requestGeneration === root.generation && onFinished)
                onFinished();
        };
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== 4 || settled)
                return;
            if (requestGeneration !== root.generation) {
                finish();
                return;
            }
            if (xhr.status < 200 || xhr.status >= 300) {
                root.error = xhr.status === 401 || xhr.status === 403 ? "Sign-in failed" : "Server unavailable";
                finish();
                return;
            }
            try {
                const response = JSON.parse(xhr.responseText)["subsonic-response"];
                if (!response || response.status !== "ok") {
                    root.error = response?.error?.code === 40 ? "Sign-in failed" : "Server returned an error";
                    finish();
                    return;
                }
                root.error = "";
                onSuccess(response);
            } catch (failure) {
                root.error = "Server response could not be read";
            }
            finish();
        };
        xhr.onerror = () => {
            if (requestGeneration === root.generation)
                root.error = "Server unavailable";
            finish();
        };
        try {
            xhr.open("GET", url, true);
            xhr.send();
        } catch (failure) {
            root.error = "Server unavailable";
            finish();
            return false;
        }
        return true;
    }

    function authorize(credentials) {
        const secret = String(credentials?.password || "");
        disconnect();
        if (!enabled || !baseUrl() || !String(username || "").trim() || !String(secret || "")) {
            error = "Enter a server, username, and password";
            return false;
        }
        password = String(secret);
        busy = true;
        return request("ping", {}, () => {
            root.connected = true;
            root.refreshLibrary();
        }, () => {
            if (!root.connected)
                root.password = "";
            root.busy = root.pendingCount > 0;
        });
    }

    function disconnect() {
        generation += 1;
        password = "";
        connected = false;
        busy = false;
        pendingCount = 0;
        playlists = [];
        albums = [];
        tracks = [];
        songShelf = [];
        selectedCollectionId = "";
        view = "songs";
        error = "";
    }

    function refreshLibrary() {
        if (!connected)
            return false;
        pendingCount = 3;
        busy = true;
        const finished = () => {
            root.pendingCount = Math.max(0, root.pendingCount - 1);
            root.busy = root.pendingCount > 0;
        };
        request("getPlaylists", {}, response => {
            root.playlists = asArray(response.playlists?.playlist).slice(0, 200).map(item => ({
                        id: String(item.id || ""),
                        title: String(item.name || "Playlist").slice(0, 120),
                        count: Number(item.songCount) || 0
                    }));
        }, finished);
        request("getAlbumList2", {
            type: "newest",
            size: 80
        }, response => {
            root.albums = asArray(response.albumList2?.album).map(item => ({
                        id: String(item.id || ""),
                        title: String(item.name || "Album").slice(0, 120),
                        artist: String(item.artist || "").slice(0, 120),
                        count: Number(item.songCount) || 0
                    }));
        }, finished);
        request("getRandomSongs", {
            size: 80
        }, response => {
            root.songShelf = asArray(response.randomSongs?.song).map(item => trackRecord(item));
            if (root.view === "songs")
                root.tracks = root.songShelf;
        }, finished);
        return true;
    }

    function showSongs() {
        view = "songs";
        selectedCollectionId = "";
        tracks = songShelf;
        return true;
    }

    function showPlaylist(id) {
        if (!connected || !playlists.some(item => item.id === id))
            return false;
        view = "playlist";
        selectedCollectionId = id;
        tracks = [];
        busy = true;
        return request("getPlaylist", {
            id: id
        }, response => {
            if (root.view === "playlist" && root.selectedCollectionId === id)
                root.tracks = asArray(response.playlist?.entry).map(item => trackRecord(item));
        }, () => root.busy = false);
    }

    function showAlbum(id) {
        if (!connected || !albums.some(item => item.id === id))
            return false;
        view = "album";
        selectedCollectionId = id;
        tracks = [];
        busy = true;
        return request("getAlbum", {
            id: id
        }, response => {
            if (root.view === "album" && root.selectedCollectionId === id)
                root.tracks = asArray(response.album?.song).map(item => trackRecord(item));
        }, () => root.busy = false);
    }

    function searchTracks(query) {
        if (!connected)
            return false;
        const requested = String(query || "").trim().slice(0, 120);
        if (!requested)
            return showSongs();
        view = "search";
        selectedCollectionId = requested;
        tracks = [];
        busy = true;
        return request("search3", {
            query: requested,
            artistCount: 0,
            albumCount: 0,
            songCount: 80
        }, response => {
            if (root.view === "search" && root.selectedCollectionId === requested)
                root.tracks = asArray(response.searchResult3?.song).map(item => trackRecord(item));
        }, () => root.busy = false);
    }

    function streamUrl(trackId) {
        return connected ? apiUrl("stream", {
            id: String(trackId || "")
        }) : "";
    }
}
