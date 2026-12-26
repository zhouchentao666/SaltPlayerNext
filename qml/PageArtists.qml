import QtQuick 2.15

Item {
    id: root
    property var groups: Lib.groups("artist")
    Connections { target: Lib; function onChanged() { root.groups = Lib.groups("artist") } }
    CmpHeader { id: header; title: "艺术家"; count: root.groups.length
        CmpIconButton { icon: "fullscreen" }
        CmpIconButton { icon: "search" } }
    Flickable {
        anchors.top: header.bottom; anchors.left: parent.left; anchors.right: parent.right
        anchors.bottom: parent.bottom
        contentHeight: grid.height + 40; clip: true
        Grid {
            id: grid; anchors.left: parent.left; anchors.leftMargin: 26
            anchors.right: parent.right; anchors.rightMargin: 26
            columns: Math.max(2, Math.floor(width / 240)); spacing: 14
            Repeater {
                model: root.groups
                Rectangle {
                    width: (grid.width - (grid.columns - 1) * 14) / grid.columns
                    height: 52; radius: T.radiusMd; color: "transparent"
                    Row {
                        anchors.fill: parent; spacing: 12
                        CmpCover { size: 44; circle: true; track: modelData.first || ({})
                                   anchors.verticalCenter: parent.verticalCenter }
                        Text { text: modelData.name; font.family: T.fontFamily; font.pixelSize: T.fsMd
                               color: T.ink; elide: Text.ElideRight; width: parent.width - 60
                               anchors.verticalCenter: parent.verticalCenter }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: Player.play((modelData.first || {}).id || "") }
                }
            }
        }
    }
    CmpEmpty { visible: root.groups.length === 0; title: "还没有艺术家"
               hint: "原生侧扫描媒体库后会出现在这里"; icon: "artist" }
}
