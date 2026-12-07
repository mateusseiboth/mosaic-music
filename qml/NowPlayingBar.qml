import QtQuick
import Mosaic.Controls

// "Tocando agora" strip above the app bar: cover, song, play/pause. Tap to
// open the now playing page.
Rectangle {
    id: bar
    property var player
    signal open()

    height: visible ? 64 : 0
    visible: player && player.current
    color: Theme.chrome

    Tilt {
        anchors.fill: parent
        anchors.rightMargin: 60
        tiltEnabled: false
        onClicked: bar.open()
        Cover {
            id: art
            x: Theme.margin
            anchors.verticalCenter: parent.verticalCenter
            width: 46; height: 46
            source: bar.player && bar.player.current ? bar.player.current.cover : ""
            name: bar.player && bar.player.current ? bar.player.current.album : ""
        }
        Column {
            anchors.left: art.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            Text {
                width: parent.width
                text: bar.player && bar.player.current ? bar.player.current.title : ""
                elide: Text.ElideRight
                color: Theme.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontNormal
            }
            Text {
                width: parent.width
                text: bar.player && bar.player.current ? bar.player.current.artist : ""
                elide: Text.ElideRight
                color: Theme.subtle
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSmall
            }
        }
    }
    RoundButton {
        anchors.right: parent.right
        anchors.rightMargin: Theme.margin
        anchors.verticalCenter: parent.verticalCenter
        size: 44
        icon: bar.player && bar.player.playing ? "pause" : "play"
        onClicked: bar.player.toggle()
    }
    // Thin progress line along the top.
    Rectangle {
        width: bar.player && bar.player.duration > 0 ? parent.width * bar.player.position / bar.player.duration : 0
        height: 2
        color: Theme.accent
    }
}
