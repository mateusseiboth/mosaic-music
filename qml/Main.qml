import QtQuick
import QtQuick.Window
import Mosaic.Controls
import Mosaic.Music

Window {
    id: win
    width: 432
    height: 960
    visible: true
    visibility: Qt.platform.pluginName === "eglfs" ? Window.FullScreen : Window.Windowed
    color: Theme.background
    title: "Música"

    Library { id: library }

    // The whole collection, parsed once per scan.
    readonly property var tracks: JSON.parse(library.tracksJson)

    Player { id: player; demo: library.demo }

    // Publish what's playing over MPRIS; take commands from other programs.
    Mpris {
        id: mpris
        onPlayPauseRequested: player.toggle()
        onPlayRequested: player.play()
        onPauseRequested: player.pause()
        onNextRequested: player.next()
        onPreviousRequested: player.previous()
    }
    Connections {
        target: player
        function onUpdated() {
            const t = player.current
            mpris.update(player.playing, t ? t.title : "", t ? t.artist : "", t ? t.album : "",
                         t ? t.cover : "", player.position, player.duration)
        }
    }

    PageStack {
        id: stack
        anchors.fill: parent
        anchors.topMargin: Qt.platform.pluginName === "wayland" ? 0 : 26
        Component.onCompleted: push(Qt.resolvedUrl("CollectionPage.qml"), { tracks: Qt.binding(() => win.tracks), player: player, library: library })
    }

    function openNowPlaying() {
        stack.push(Qt.resolvedUrl("NowPlayingPage.qml"), { player: player })
    }

    // Development: `--screenshots=<dir>` walks through the main screens.
    Timer {
        readonly property string dir: {
            const a = Qt.application.arguments.find(s => s.startsWith("--screenshots="))
            return a ? a.split("=")[1] : ""
        }
        property int step: 0
        interval: 1300
        repeat: true
        running: dir.length > 0
        onTriggered: {
            const save = n => win.contentItem.grabToImage(r => r.saveToFile(dir + "/" + n + ".png"))
            const page = () => stack.get(0)
            const steps = [
                () => save("artists"),
                () => page().pivot.goTo(1),
                () => save("albums"),
                () => page().pivot.goTo(2),
                () => save("songs"),
                () => page().openAlbum("Maré Alta"),
                () => save("album"),
                () => { player.playList(page().albumTracks, 1) },
                () => save("album-playing"),
                () => win.openNowPlaying(),
                () => save("now-playing"),
                () => { stack.pop(); stack.pop() },
                () => { page().pivot.goTo(2) },
                () => page().showJump(),
                () => save("jump"),
            ]
            if (step < steps.length) steps[step]()
            else Qt.quit()
            step++
        }
    }
}
