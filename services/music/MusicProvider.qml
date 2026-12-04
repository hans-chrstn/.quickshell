import QtQuick

QtObject {
    property string providerId: ""
    property string displayName: ""
    property bool enabled: false
    property bool connected: false
    property bool busy: false
    property string error: ""
    property string view: "songs"
    property string selectedCollectionId: ""
    property var playlists: []
    property var albums: []
    property var tracks: []

    function authorize(credentials) {
        return false;
    }

    function disconnect() {
    }

    function refreshLibrary() {
        return false;
    }

    function showSongs() {
        return false;
    }

    function showPlaylist(id) {
        return false;
    }

    function showAlbum(id) {
        return false;
    }

    function searchTracks(query) {
        return false;
    }

    function streamUrl(trackId) {
        return "";
    }
}
