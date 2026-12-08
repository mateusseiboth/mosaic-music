import QtQuick
import Mosaic.Controls

// Alphabetical list with the phone's letter tiles; tapping a letter opens
// the jump grid. `items`: [{title, subtitle, key}] (sorted here).
Item {
    id: root

    property var items: []
    property bool showCover: false
    signal picked(var item)

    function letterOf(s) {
        const c = (s || "").normalize("NFD").charAt(0).toLowerCase()
        return (c >= "a" && c <= "z") ? c : "#"
    }
    function showJump() { jump.open = true }

    ListModel { id: model }
    function rebuild() {
        model.clear()
        const key = r => r.letter === "#" ? " " : r.letter
        const rows = root.items.map(i => Object.assign({ letter: root.letterOf(i.title), subtitle: "", cover: "" }, i))
        rows.sort((a, b) => key(a).localeCompare(key(b)) || a.title.localeCompare(b.title, "pt", { sensitivity: "base" }))
        for (const r of rows) model.append({ title: r.title, subtitle: r.subtitle, letter: r.letter, cover: r.cover || "", payload: JSON.stringify(r) })
    }
    onItemsChanged: rebuild()

    ListView {
        id: list
        anchors.fill: parent
        clip: true
        model: model
        section.property: "letter"
        section.delegate: Item {
            required property string section
            width: ListView.view.width
            height: 66
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 50; height: 50
                color: "transparent"
                border.color: Theme.accent
                border.width: 2
                Text {
                    anchors { left: parent.left; bottom: parent.bottom; margins: 5 }
                    text: section
                    color: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontLarge
                    font.weight: Font.Light
                }
            }
            MouseArea { anchors.fill: parent; onClicked: jump.open = true }
        }
        delegate: Tilt {
            id: row
            required property string title
            required property string subtitle
            required property string cover
            required property string payload
            width: ListView.view.width
            height: root.showCover ? 66 : (subtitle ? 62 : 48)
            onClicked: root.picked(JSON.parse(payload))

            Cover {
                id: art
                visible: root.showCover
                width: root.showCover ? 54 : 0
                height: 54
                anchors.verticalCenter: parent.verticalCenter
                source: row.cover
                name: row.title
            }
            Column {
                anchors.left: art.right
                anchors.leftMargin: root.showCover ? 14 : 0
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    width: parent.width
                    text: row.title
                    elide: Text.ElideRight
                    color: Theme.foreground
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMediumLarge
                }
                Text {
                    width: parent.width
                    visible: row.subtitle.length > 0
                    text: row.subtitle
                    elide: Text.ElideRight
                    color: Theme.subtle
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSmall
                }
            }
        }
    }

    // Jump grid: every letter, the ones with entries in the accent colour.
    Rectangle {
        id: jump
        property bool open: false
        parent: root.Window.contentItem
        anchors.fill: parent
        z: 100
        // O véu segue o fundo da página: escuro no tema escuro, claro no claro.
        color: Theme.light ? "#e6ffffff" : "#e6000000"
        visible: opacity > 0
        opacity: open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }
        MouseArea { anchors.fill: parent; onClicked: jump.open = false }

        readonly property var present: {
            const s = {}
            for (let i = 0; i < model.count; i++) s[model.get(i).letter] = true
            return s
        }
        Grid {
            anchors.centerIn: parent
            columns: 4
            spacing: 8
            Repeater {
                model: "#abcdefghijklmnopqrstuvwxyz".split("")
                delegate: Rectangle {
                    id: cell
                    required property string modelData
                    readonly property bool has: !!jump.present[modelData]
                    width: 86; height: 86
                    color: has ? Theme.accent : Theme.chrome
                    Text {
                        anchors { left: parent.left; bottom: parent.bottom; margins: 8 }
                        text: cell.modelData
                        color: cell.has ? "#ffffff" : Theme.light ? Theme.disabled : "#555555"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontLarge
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: cell.has
                        onClicked: {
                            for (let i = 0; i < model.count; i++)
                                if (model.get(i).letter === cell.modelData) {
                                    list.positionViewAtIndex(i, ListView.Beginning)
                                    list.contentY -= 66
                                    break
                                }
                            jump.open = false
                        }
                    }
                }
            }
        }
    }
}
