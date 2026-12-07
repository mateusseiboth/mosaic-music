import QtQuick
import Mosaic.Controls

// Now playing, 8.1 style: the artist in big light type running off the
// edge, the cover, song and album, progress with times, round controls.
// Swipe the cover to change song.
Page {
    id: page
    property var player
    readonly property var t: player ? player.current : null

    Rectangle { anchors.fill: parent; color: Theme.background }

    Label { id: small; x: Theme.pageMargin; y: Theme.margin; text: "Tocando agora"; textStyle: "title" }
    Text {
        id: artist
        x: Theme.pageMargin - 2
        anchors.top: small.bottom
        anchors.topMargin: -6
        text: page.t ? page.t.artist.toLowerCase() : ""
        color: Theme.foreground
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontPivotHeader
        font.weight: Font.Light
        // Runs off the right edge, as on the phone.
    }

    Cover {
        id: art
        x: Theme.pageMargin
        anchors.top: artist.bottom
        anchors.topMargin: Theme.margin
        width: page.width - Theme.pageMargin * 2
        height: width
        source: page.t ? page.t.cover : ""
        name: page.t ? page.t.album : ""

        transform: Translate { x: swipe.active ? swipe.translation.x : 0 }
        DragHandler {
            id: swipe
            target: null
            yAxis.enabled: false
            onActiveChanged: if (!active) {
                if (translation.x < -80) page.player.next()
                else if (translation.x > 80) page.player.previous()
            }
        }
    }

    Column {
        id: info
        x: Theme.pageMargin
        anchors.top: art.bottom
        anchors.topMargin: Theme.margin
        width: art.width
        Text {
            width: parent.width
            text: page.t ? page.t.title : ""
            elide: Text.ElideRight
            color: Theme.foreground
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontLarge
        }
        Text {
            width: parent.width
            text: page.t ? page.t.album : ""
            elide: Text.ElideRight
            color: Theme.subtle
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontNormal
        }
    }

    Item {
        id: progress
        x: Theme.pageMargin
        anchors.top: info.bottom
        anchors.topMargin: Theme.margin
        width: art.width
        height: 30
        ProgressBar {
            width: parent.width
            value: page.player && page.player.duration > 0 ? page.player.position / page.player.duration : 0
        }
        Text {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            text: page.player ? page.player.time(page.player.position) : ""
            color: Theme.subtle
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSmall
        }
        Text {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            text: page.player ? "-" + page.player.time(page.player.duration - page.player.position) : ""
            color: Theme.subtle
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSmall
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: progress.bottom
        anchors.topMargin: Theme.pageMargin
        spacing: Theme.pageMargin * 1.5
        RoundButton { anchors.verticalCenter: parent.verticalCenter; icon: "previous"; size: 58; onClicked: page.player.previous() }
        RoundButton { anchors.verticalCenter: parent.verticalCenter; icon: page.player && page.player.playing ? "pause" : "play"; size: 76; onClicked: page.player.toggle() }
        RoundButton { anchors.verticalCenter: parent.verticalCenter; icon: "next"; size: 58; onClicked: page.player.next() }
    }

    AppBar {
        buttons: [
            AppBarButton {
                icon: "shuffle"
                text: page.player && page.player.shuffle ? "embaralhar: sim" : "embaralhar: não"
                onClicked: page.player.shuffle = !page.player.shuffle
            },
            AppBarButton {
                icon: "repeat"
                text: !page.player ? "" : page.player.repeat === "none" ? "repetir: não"
                    : page.player.repeat === "all" ? "repetir: tudo" : "repetir: uma"
                onClicked: page.player.cycleRepeat()
            }
        ]
    }
}
