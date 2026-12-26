import QtQuick 2.15

Item {
    id: root
    property var groups: Lib.groups("album")
    Connections { target: Lib; function onChanged() { root.groups = Lib.groups("album") } }
    CmpHeader { id: header; title: "专辑"; count: root.groups.length
        CmpIconButton { icon: "sort" }
        CmpIconButton { icon: "search" } }
    Flickable {
        anchors.top: header.bottom; anchors.left: parent.left; anchors.right: parent.right
        anchors.bottom: parent.bottom
        contentHeight: grid.height + 40; clip: true
        Grid {
            id: grid; anchors.left: parent.left; anchors.leftMargin: 26
            anchors.right: parent.right; anchors.rightMargin: 26
            columns: Math.max(2, Math.floor(width / 220)); spacing: 18
            Repeater {
                model: root.groups
                Column {
                    width: (grid.width - (grid.columns - 1) * 18) / grid.columns
                    Rectangle {
                        width: parent.width; height: parent.width * 0.92
                        radius: T.radiusMd; color: T.hover
                        border.color: T.border; border.width: 0.8; clip: true
                        CmpCover { fill: true; track: modelData.first || ({}) }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: Player.play((modelData.first || {}).id || "") }
                    }
                    Item { width: 1; height: 8 }
                    Text { text: modelData.name; font.family: T.fontFamily; font.pixelSize: 13.5
                           font.weight: T.fwMedium; color: T.ink; elide: Text.ElideRight; width: parent.width }
                    Row {
                        width: parent.width
                        Text { text: modelData.count + " 首歌曲"; font.family: T.fontFamily
                               font.pixelSize: T.fsSm; color: T.inkFaint }
                        Item { width: parent.width - 120; height: 1 }
                        Text { text: (modelData.first || {}).artist || ""; font.family: T.fontFamily
                               font.pixelSize: T.fsSm; color: T.inkFaint; elide: Text.ElideRight
                               width: 90; horizontalAlignment: Text.AlignRight }
                    }
                }
            }
        }
    }
    CmpEmpty { visible: root.groups.length === 0; title: "还没有专辑"
               hint: "原生侧扫描媒体库后会出现在这里"; icon: "album" }
}
