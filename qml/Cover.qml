import QtQuick
import Mosaic.Controls

// Album art, or (no cover) a coloured square with the album's initial, the
// colour picked from the album name so each album keeps its own.
Item {
    id: cover
    property string source
    property string name

    readonly property var colors: ["#1ba1e2", "#a4c400", "#e51400", "#fa6800", "#6a00ff",
                                    "#d80073", "#00aba9", "#825a2c", "#647687", "#f0a30a"]
    function hash(s) { let h = 0; for (let i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) & 0xffff; return h }

    Rectangle {
        anchors.fill: parent
        visible: img.status !== Image.Ready
        color: cover.colors[cover.hash(cover.name) % cover.colors.length]
        Text {
            anchors { left: parent.left; bottom: parent.bottom; margins: parent.width * 0.08 }
            text: cover.name.charAt(0).toLowerCase()
            color: "white"
            font.family: Theme.fontFamily
            font.pixelSize: parent.height * 0.42
            font.weight: Font.Light
        }
    }
    Image {
        id: img
        anchors.fill: parent
        source: cover.source
        sourceSize: Qt.size(Math.round(cover.width * 2), Math.round(cover.height * 2))
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: status === Image.Ready
    }
}
