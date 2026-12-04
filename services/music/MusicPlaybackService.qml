pragma Singleton

import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    property var provider: null
    property var queue: []
    property int queueIndex: -1
    property int uniqueId: 0
    property bool shuffle: false
    property int loopState: MprisLoopState.None
    property var shuffleHistory: []
    property string error: ""
    readonly property string dbusName: "qs.remote-music"
    readonly property string identity: provider ? String(provider.displayName || "Music library") : "Music library"
    readonly property bool hasTrack: queueIndex >= 0 && queueIndex < queue.length
    readonly property var currentTrack: hasTrack ? queue[queueIndex] : null
    readonly property string trackTitle: currentTrack?.title || ""
    readonly property string trackArtist: currentTrack?.artist || ""
    readonly property string trackAlbum: currentTrack?.album || ""
    readonly property string trackArtUrl: currentTrack?.artworkUrl || ""
    readonly property bool isPlaying: mediaPlayer.playbackState === MediaPlayer.PlayingState
    readonly property bool canControl: hasTrack
    readonly property bool canTogglePlaying: hasTrack
    readonly property bool canSeek: hasTrack && length > 0
    readonly property bool positionSupported: hasTrack
    readonly property bool lengthSupported: length > 0
    readonly property bool canGoPrevious: queue.length > 1 && (queueIndex > 0 || shuffleHistory.length > 0 || loopState === MprisLoopState.Playlist)
    readonly property bool canGoNext: queue.length > 1 && (queueIndex < queue.length - 1 || shuffle || loopState === MprisLoopState.Playlist)
    readonly property bool shuffleSupported: hasTrack
    readonly property bool loopSupported: hasTrack
    readonly property real position: hasTrack ? Math.max(0, Number(mediaPlayer.position) || 0) / 1000 : 0
    readonly property real length: hasTrack ? Math.max(0, Number(mediaPlayer.duration) || Number(currentTrack?.duration) * 1000 || 0) / 1000 : 0

    function snapshot() {
        return {
            hasTrack: hasTrack,
            playing: isPlaying,
            title: trackTitle,
            position: position,
            length: length,
            outputDevice: audioOutput.device.description,
            defaultOutputDevice: mediaDevices.defaultAudioOutput.description,
            outputVolume: audioOutput.volume,
            outputMuted: audioOutput.muted,
            error: error
        };
    }

    function start(sourceProvider, trackQueue, index) {
        const normalized = Array.isArray(trackQueue) ? trackQueue.filter(track => track && String(track.id || "").length > 0).slice(0, 500) : [];
        const targetId = trackQueue?.[index]?.id;
        const normalizedIndex = normalized.findIndex(track => track.id === targetId);
        if (!sourceProvider?.connected || normalized.length === 0 || normalizedIndex < 0)
            return false;
        provider = sourceProvider;
        queue = normalized;
        shuffleHistory = [];
        return playIndex(normalizedIndex);
    }

    function playIndex(index) {
        if (!provider?.connected || index < 0 || index >= queue.length)
            return false;
        const nextUrl = provider.streamUrl(queue[index].id);
        if (!nextUrl)
            return false;
        queueIndex = index;
        uniqueId += 1;
        error = "";
        mediaPlayer.source = nextUrl;
        mediaPlayer.play();
        return true;
    }

    function togglePlaying() {
        if (!hasTrack)
            return false;
        if (isPlaying)
            mediaPlayer.pause();
        else
            mediaPlayer.play();
        return true;
    }

    function next() {
        if (!hasTrack)
            return false;
        if (shuffle && queue.length > 1) {
            const remaining = queue.map((track, index) => index).filter(index => index !== queueIndex);
            shuffleHistory = shuffleHistory.concat([queueIndex]).slice(-100);
            return playIndex(remaining[Math.floor(Math.random() * remaining.length)]);
        }
        if (queueIndex < queue.length - 1)
            return playIndex(queueIndex + 1);
        if (loopState === MprisLoopState.Playlist)
            return playIndex(0);
        mediaPlayer.stop();
        return false;
    }

    function previous() {
        if (!hasTrack)
            return false;
        if (position > 3) {
            mediaPlayer.position = 0;
            return true;
        }
        if (shuffleHistory.length > 0) {
            const history = shuffleHistory.slice();
            const previousIndex = history.pop();
            shuffleHistory = history;
            return playIndex(previousIndex);
        }
        if (queueIndex > 0)
            return playIndex(queueIndex - 1);
        if (loopState === MprisLoopState.Playlist)
            return playIndex(queue.length - 1);
        return false;
    }

    function seek(deltaSeconds) {
        if (!canSeek || !Number.isFinite(Number(deltaSeconds)))
            return false;
        mediaPlayer.position = Math.max(0, Math.min(length * 1000, mediaPlayer.position + Number(deltaSeconds) * 1000));
        return true;
    }

    function stop() {
        mediaPlayer.stop();
        mediaPlayer.source = "";
        provider = null;
        queue = [];
        queueIndex = -1;
        shuffleHistory = [];
        error = "";
    }

    MediaDevices {
        id: mediaDevices
    }

    MediaPlayer {
        id: mediaPlayer
        audioOutput: AudioOutput {
            id: audioOutput
            device: mediaDevices.defaultAudioOutput
        }
        onMediaStatusChanged: if (mediaStatus === MediaPlayer.EndOfMedia) {
            if (root.loopState === MprisLoopState.Track)
                root.playIndex(root.queueIndex);
            else
                root.next();
        }
        onErrorOccurred: root.error = "Could not play this track"
    }
}
