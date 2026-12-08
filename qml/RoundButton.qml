import QtQuick
import Mosaic.Controls

// Round outlined button (WP media controls). Pressed: a disc in the text colour.
Tilt {
    id: b
    property string icon
    property real size: 60
    width: size
    height: size

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: b.pressed ? Theme.foreground : "transparent"
        border.color: Theme.foreground
        border.width: 2
    }
    Icon {
        anchors.centerIn: parent
        name: b.icon
        size: b.size * 0.42
        opacity: b.pressed ? 0.2 : 1
    }
}
