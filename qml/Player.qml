import QtQuick
import QtMultimedia

// Playback queue around QtMultimedia's MediaPlayer. In demo mode (no real
// files) a timer stands in for the player so the UI can be shown.
Item {
    id: player

    property bool demo: false
    property var queue: []          // track objects
    property int index: -1
    property bool shuffle: false
    property string repeat: "none"  // none | all | one
    readonly property var current: index >= 0 && index < queue.length ? queue[index] : null

    property bool playing: false
    property real position: 0       // seconds
    readonly property real duration: current ? (demo || media.duration <= 0 ? current.duration : media.duration / 1000) : 0

    // Any change worth publishing (MPRIS).
    signal updated()
    onPlayingChanged: updated()
    onIndexChanged: updated()

    MediaPlayer {
        id: media
        audioOutput: AudioOutput {}
        onPositionChanged: if (!player.demo) player.position = position / 1000
        onMediaStatusChanged: if (mediaStatus === MediaPlayer.EndOfMedia) player.finished()
        onErrorOccurred: (error, message) => console.warn("mosaic-music:", message)
    }

    Timer {
        interval: 1000
        repeat: true
        running: player.demo && player.playing
        onTriggered: {
            player.position += 1
            if (player.position >= player.duration) player.finished()
        }
    }

    function load(i, autoplay) {
        if (i < 0 || i >= queue.length) return
        index = i
        position = 0
        if (!demo) {
            media.source = queue[i].url
            if (autoplay) media.play()
        }
        playing = autoplay
        updated()
    }

    function playList(list, start) {
        let q = list.slice()
        let s = start || 0
        if (shuffle) {
            const first = q.splice(s, 1)[0]
            for (let i = q.length - 1; i > 0; i--) {
                const j = Math.floor(Math.random() * (i + 1));
                [q[i], q[j]] = [q[j], q[i]]
            }
            q.unshift(first)
            s = 0
        }
        queue = q
        load(s, true)
    }

    function play() { if (!current) return; if (!demo) media.play(); playing = true }
    function pause() { if (!demo) media.pause(); playing = false }
    function toggle() { playing ? pause() : play() }

    function next() {
        if (!queue.length) return
        if (index + 1 < queue.length) load(index + 1, true)
        else if (repeat === "all") load(0, true)
        else { pause(); position = 0 }
    }
    function previous() {
        // WP: a few seconds in, "previous" restarts the song.
        if (position > 3 || index === 0) { position = 0; if (!demo) media.position = 0; return }
        load(index - 1, true)
    }
    function finished() {
        if (repeat === "one") load(index, true)
        else next()
    }
    function cycleRepeat() {
        repeat = repeat === "none" ? "all" : repeat === "all" ? "one" : "none"
    }

    function time(s) {
        s = Math.max(0, Math.floor(s))
        return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2)
    }
}
