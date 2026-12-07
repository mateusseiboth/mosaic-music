import QtQuick
import Mosaic.Controls

// Albums as a two-column grid of covers with title and artist below.
GridView {
    id: grid
    property var albums: []      // [{album, artist, cover}]
    signal picked(var album)

    clip: true
    cellWidth: width / 2
    cellHeight: cellWidth + 52
    model: albums
    delegate: Tilt {
        id: cell
        required property var modelData
        width: grid.cellWidth
        height: grid.cellHeight
        onClicked: grid.picked(modelData)
        Cover {
            id: art
            x: 0
            width: grid.cellWidth - Theme.margin
            height: width
            source: cell.modelData.cover
            name: cell.modelData.album
        }
        Column {
            anchors.top: art.bottom
            anchors.topMargin: 4
            width: art.width
            Text {
                width: parent.width
                text: cell.modelData.album
                elide: Text.ElideRight
                color: Theme.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontNormal
            }
            Text {
                width: parent.width
                text: cell.modelData.artist
                elide: Text.ElideRight
                color: Theme.subtle
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSmall
            }
        }
    }
}
