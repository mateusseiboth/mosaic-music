import QtQuick
import Mosaic.Controls

// An artist or album: small-caps artist, big header, (album) cover, songs.
Page {
    id: page
    property var player
    property string title
    property string header
    property string cover
    property string album
    property var list: []

    Rectangle { anchors.fill: parent; color: Theme.background }

    Label { id: t; x: Theme.pageMargin; y: Theme.margin; text: page.title; textStyle: "title" }
    Label {
        id: h
        x: Theme.pageMargin - 2
        anchors.top: t.bottom
        anchors.topMargin: -4
        width: page.width - Theme.pageMargin
        text: page.header
        textStyle: "huge"
        wrapMode: Text.NoWrap
        elide: Text.ElideRight
    }

    ListView {
        id: songs
        anchors { top: h.bottom; topMargin: Theme.margin; left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 64.8 }
        anchors.leftMargin: Theme.pageMargin
        anchors.rightMargin: Theme.pageMargin
        clip: true
        model: page.list
        header: Item {
            width: ListView.view.width
            height: page.album ? art.height + Theme.pageMargin : 0
            visible: page.album.length > 0
            Cover {
                id: art
                width: Math.min(parent.width * 0.6, 220)
                height: width
                source: page.cover
                name: page.album
            }
            Column {
                anchors.left: art.right
                anchors.leftMargin: Theme.pageMargin
                anchors.bottom: art.bottom
                Label { text: page.list.length + (page.list.length === 1 ? " música" : " músicas"); textStyle: "subtle" }
                Label {
                    text: {
                        let s = 0
                        for (const x of page.list) s += x.duration
                        return Math.round(s / 60) + " min"
                    }
                    textStyle: "subtle"
                }
            }
        }
        delegate: Tilt {
            id: row
            required property var modelData
            required property int index
            readonly property bool isCurrent: page.player.current && page.player.current.title === modelData.title
                                              && page.player.current.album === modelData.album
            width: ListView.view.width
            height: 56
            onClicked: page.player.playList(page.list, index)
            Text {
                id: num
                width: 34
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.track > 0 ? row.modelData.track : row.index + 1
                color: row.isCurrent ? Theme.accent : Theme.subtle
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMediumLarge
                font.weight: Font.Light
            }
            Column {
                anchors.left: num.right
                anchors.right: dur.left
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    width: parent.width
                    text: row.modelData.title
                    elide: Text.ElideRight
                    color: row.isCurrent ? Theme.accent : Theme.foreground
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMediumLarge
                }
                Text {
                    width: parent.width
                    visible: !page.album
                    text: row.modelData.album
                    elide: Text.ElideRight
                    color: Theme.subtle
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSmall
                }
            }
            Text {
                id: dur
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: page.player.time(row.modelData.duration)
                color: Theme.subtle
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSmall
            }
        }
    }

    AppBar {
        buttons: [
            AppBarButton { icon: "play"; text: "reproduzir"; onClicked: page.player.playList(page.list, 0) },
            AppBarButton { icon: "shuffle"; text: "embaralhar"; onClicked: { page.player.shuffle = true; page.player.playList(page.list, Math.floor(Math.random() * page.list.length)) } }
        ]
    }
}
