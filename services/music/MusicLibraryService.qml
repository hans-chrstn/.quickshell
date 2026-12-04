pragma Singleton

import QtQuick
import Quickshell
import qs.services.config
import qs.services.media
import qs.services.music

Singleton {
    id: root

    property string activeProviderId: "navidrome"
    property string restoredIdentity: ""
    property bool manualRestore: false
    property string credentialError: ""
    readonly property var providers: [navidrome]
    readonly property var activeProvider: providers.find(provider => provider.providerId === activeProviderId && provider.enabled) || null
    readonly property bool enabled: activeProvider !== null
    readonly property bool connected: activeProvider?.connected || false
    readonly property bool busy: activeProvider?.busy || false
    readonly property string error: credentialError || activeProvider?.error || MusicSecretService.error || ""
    readonly property var playlists: activeProvider?.playlists || []
    readonly property var albums: activeProvider?.albums || []
    readonly property var tracks: activeProvider?.tracks || []
    readonly property string view: activeProvider?.view || "songs"
    readonly property string selectedCollectionId: activeProvider?.selectedCollectionId || ""

    onConnectedChanged: {
        if (connected && ConfigService.navidromeRememberPassword)
            saveCredential();
        if (MusicPlaybackService.provider && !MusicPlaybackService.provider.connected)
            MusicPlaybackService.stop();
    }

    function credentialIdentity() {
        return String(ConfigService.navidromeUrl || "") + "\n" + String(ConfigService.navidromeUsername || "");
    }

    function saveCredential() {
        if (!navidrome.connected || !navidrome.password || !MusicSecretService.available)
            return false;
        return MusicSecretService.store(JSON.stringify({
            serverUrl: ConfigService.navidromeUrl,
            username: ConfigService.navidromeUsername,
            password: navidrome.password
        }));
    }

    function restoreCredential(manual) {
        if (!ConfigService.navidromeRememberPassword || !ConfigService.navidromeEnabled || connected || busy)
            return false;
        if (!MusicSecretService.available) {
            if (manual)
                credentialError = "Keyring unavailable";
            return false;
        }
        if (MusicSecretService.busy)
            return false;
        credentialError = "";
        const started = MusicSecretService.lookup();
        if (started)
            manualRestore = Boolean(manual);
        return started;
    }

    function restoreOnce() {
        if (!ConfigService.loaded || !ConfigService.navidromeRememberPassword || !ConfigService.navidromeEnabled || !ConfigService.navidromeUrl || !ConfigService.navidromeUsername)
            return;
        const identity = credentialIdentity();
        if (restoredIdentity === identity)
            return;
        if (restoreCredential(false))
            restoredIdentity = identity;
    }

    function selectProvider(id) {
        if (!providers.some(provider => provider.providerId === id && provider.enabled))
            return false;
        activeProviderId = id;
        return true;
    }

    function authorize(credentials) {
        credentialError = "";
        return activeProvider?.authorize(credentials) || false;
    }

    function disconnect() {
        activeProvider?.disconnect();
    }

    function refreshLibrary() {
        return activeProvider?.refreshLibrary() || false;
    }

    function showSongs() {
        return activeProvider?.showSongs() || false;
    }

    function showPlaylist(id) {
        return activeProvider?.showPlaylist(id) || false;
    }

    function showAlbum(id) {
        return activeProvider?.showAlbum(id) || false;
    }

    function searchTracks(query) {
        return activeProvider?.searchTracks(query) || false;
    }

    function playTrack(id) {
        const provider = activeProvider;
        if (!provider?.connected)
            return false;
        const index = tracks.findIndex(track => track.id === id);
        if (index < 0 || !MusicPlaybackService.start(provider, tracks, index))
            return false;
        PlayerService.selectPlayer(MusicPlaybackService.dbusName);
        return true;
    }

    function snapshot() {
        return {
            activeProviderId: activeProviderId,
            enabled: enabled,
            connected: connected,
            busy: busy,
            error: error,
            playlistCount: playlists.length,
            albumCount: albums.length,
            trackCount: tracks.length,
            view: view,
            playback: MusicPlaybackService.snapshot(),
            rememberEnabled: ConfigService.navidromeRememberPassword,
            keyringAvailable: MusicSecretService.available,
            keyringBusy: MusicSecretService.busy,
            providers: providers.map(provider => ({
                        id: provider.providerId,
                        name: provider.displayName,
                        enabled: provider.enabled,
                        connected: provider.connected
                    }))
        };
    }

    NavidromeProvider {
        id: navidrome
        enabled: ConfigService.navidromeEnabled
        serverUrl: ConfigService.navidromeUrl
        username: ConfigService.navidromeUsername
    }

    Connections {
        target: ConfigService

        function onLoadedChanged() {
            root.restoreOnce();
        }

        function onNavidromeEnabledChanged() {
            root.restoreOnce();
        }

        function onNavidromeRememberPasswordChanged() {
            if (!ConfigService.loaded)
                return;
            if (ConfigService.navidromeRememberPassword) {
                if (root.connected)
                    root.saveCredential();
                else
                    root.restoreOnce();
            } else if (MusicSecretService.available) {
                if (!MusicSecretService.clear())
                    root.credentialError = "Keyring unavailable";
            }
        }

        function onNavidromeUrlChanged() {
            root.restoreOnce();
        }

        function onNavidromeUsernameChanged() {
            root.restoreOnce();
        }
    }

    Connections {
        target: MusicSecretService

        function onLookedUp(secret) {
            const manual = root.manualRestore;
            root.manualRestore = false;
            if (!ConfigService.navidromeRememberPassword)
                return;
            if (root.connected) {
                root.saveCredential();
                return;
            }
            if (root.busy)
                return;
            try {
                const record = JSON.parse(secret);
                if (record.serverUrl === ConfigService.navidromeUrl && record.username === ConfigService.navidromeUsername && typeof record.password === "string" && record.password.length > 0) {
                    root.authorize({
                        password: record.password
                    });
                    return;
                }
            } catch (failure) {}
            if (manual)
                root.credentialError = "No saved sign-in for this server";
        }

        function onCleared(success) {
            if (!success)
                root.credentialError = "Could not remove saved sign-in";
            else if (ConfigService.navidromeRememberPassword && root.connected)
                root.saveCredential();
        }
    }

    Component.onCompleted: restoreOnce()
}
