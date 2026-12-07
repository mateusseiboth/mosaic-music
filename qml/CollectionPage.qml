import QtQuick
import Mosaic.Controls

// The collection: pivot artistas | álbuns | músicas | listas de reprodução,
// the "tocando agora" strip and the app bar.
Page {
    id: page

    property var tracks: []
    property var player
    property var library
    property alias pivot: pivot
    property var albumTracks: []

    Rectangle { anchors.fill: parent; color: Theme.background }

    readonly property var artists: {
        const m = {}
        for (const t of tracks) {
            const a = m[t.artist] = m[t.artist] || { title: t.artist, albums: {}, songs: 0 }
            a.albums[t.album] = true
            a.songs++
        }
        return Object.values(m).map(a => {
            const n = Object.keys(a.albums).length
            return { title: a.title, subtitle: n + (n === 1 ? " álbum, " : " álbuns, ") + a.songs + (a.songs === 1 ? " música" : " músicas"), kind: "artist" }
        })
    }
    readonly property var albums: {
        const m = {}
        for (const t of tracks) {
            const k = t.artist + "\u001f" + t.album
            m[k] = m[k] || { album: t.album, artist: t.artist, cover: t.cover }
            if (!m[k].cover && t.cover) m[k].cover = t.cover
        }
        return Object.values(m).sort((a, b) => a.album.localeCompare(b.album, "pt", { sensitivity: "base" }))
    }
    readonly property var songs: tracks.map((t, i) => ({ title: t.title, subtitle: t.artist, kind: "song", index: i }))

    function openArtist(name) {
        const list = tracks.filter(t => t.artist === name)
            .sort((a, b) => a.album.localeCompare(b.album) || a.track - b.track)
        page.stack.push(Qt.resolvedUrl("DetailPage.qml"), { player: player, title: name, header: "músicas", list: list, cover: "" })
    }
    function openAlbum(name) {
        const list = tracks.filter(t => t.album === name).sort((a, b) => a.track - b.track)
        albumTracks = list
        const first = list[0] || {}
        page.stack.push(Qt.resolvedUrl("DetailPage.qml"), { player: player, title: first.artist || "", header: name.toLowerCase(), list: list, cover: first.cover || "", album: name })
    }
    function showJump() {
        const cur = [artistList, null, songList, null][pivot.currentIndex]
        if (cur) cur.showJump()
    }

    Pivot {
        id: pivot
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: nowBar.top }
        title: "Música"

        PivotItem {
            header: "artistas"
            LetterList {
                id: artistList
                anchors.fill: parent
                anchors.leftMargin: Theme.pageMargin
                anchors.rightMargin: Theme.pageMargin
                items: page.artists
                onPicked: (item) => page.openArtist(item.title)
            }
        }
        PivotItem {
            header: "álbuns"
            AlbumGrid {
                anchors.fill: parent
                anchors.leftMargin: Theme.pageMargin
                anchors.rightMargin: Theme.pageMargin - Theme.margin
                albums: page.albums
                onPicked: (a) => page.openAlbum(a.album)
            }
        }
        PivotItem {
            header: "músicas"
            LetterList {
                id: songList
                anchors.fill: parent
                anchors.leftMargin: Theme.pageMargin
                anchors.rightMargin: Theme.pageMargin
                items: page.songs
                onPicked: (item) => {
                    const sorted = page.tracks.slice().sort((a, b) => a.title.localeCompare(b.title, "pt", { sensitivity: "base" }))
                    const t = page.tracks[item.index]
                    page.player.playList(sorted, sorted.indexOf(t))
                }
            }
        }
        PivotItem {
            header: "listas de reprodução"
            Column {
                x: Theme.pageMargin
                width: parent.width - Theme.pageMargin * 2
                spacing: Theme.margin
                ListItem {
                    width: parent.width
                    title: "embaralhar tudo"
                    subtitle: page.tracks.length + " músicas"
                    icon: "shuffle"
                    onClicked: { page.player.shuffle = true; page.player.playList(page.tracks, Math.floor(Math.random() * page.tracks.length)) }
                }
                Label {
                    width: parent.width
                    text: "Nenhuma lista de reprodução ainda."
                    textStyle: "subtle"
                }
            }
        }
    }

    // Empty library: say where music is looked for.
    Label {
        visible: page.tracks.length === 0 && page.library && !page.library.scanning
        x: Theme.pageMargin
        y: 170
        width: page.width - Theme.pageMargin * 2
        text: "Nenhuma música encontrada. Coloque arquivos de música na pasta Música do telefone."
        textStyle: "subtle"
    }

    NowPlayingBar {
        id: nowBar
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 64.8 }
        player: page.player
        onOpen: page.Window.window.openNowPlaying()
    }

    AppBar {
        buttons: [
            AppBarButton { icon: "shuffle"; text: "embaralhar"; onClicked: { page.player.shuffle = true; page.player.playList(page.tracks, Math.floor(Math.random() * Math.max(1, page.tracks.length))) } },
            AppBarButton { icon: "play"; text: "tocando agora"; enabled: !!page.player.current; onClicked: page.Window.window.openNowPlaying() }
        ]
        menuItems: [
            AppBarMenuItem { text: "atualizar coleção"; onTriggered: page.library.rescan() }
        ]
    }
}
