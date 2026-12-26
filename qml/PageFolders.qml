import QtQuick 2.15

Item {
    id: root
    property var groups: Lib.groups("folder")
    Connections { target: Lib; function onChanged() { root.groups = Lib.groups("folder") } }
    CmpHeader { id: header; title: "文件夹"; count: root.groups.length }
    Flickable {
        anchors.top: header.bottom; anchors.left: parent.left; anchors.right: parent.right
        anchors.bottom: parent.bottom
        contentHeight: col.height + 40; clip: true
        Column {
            id: col; anchors.left: parent.left; anchors.leftMargin: 26
            anchors.right: parent.right; anchors.rightMargin: 26
            spacing: 10
            Repeater {
                model: root.groups
                Rectangle {
                    width: col.width; height: 56; radius: T.radiusMd
                    color: T.surface; border.color: T.border; border.width: 0.8
                    Row {
                        anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16; spacing: 14
                        CmpIcon { name: "folder"; size: 20; color: T.inkSub
                                  anchors.verticalCenter: parent.verticalCenter }
                        Text { text: modelData.name; font.family: T.fontFamily; font.pixelSize: T.fsMd
                               color: T.ink; width: parent.width - 140; elide: Text.ElideRight
                               anchors.verticalCenter: parent.verticalCenter }
                        Text { text: modelData.count + " 首歌曲"; font.family: T.fontFamily
                               font.pixelSize: T.fsSm; color: T.inkFaint
                               anchors.verticalCenter: parent.verticalCenter }
                        CmpIcon { name: "chevron"; size: 16; color: T.inkFaint
                                  anchors.verticalCenter: parent.verticalCenter }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: Player.play((modelData.first || {}).id || "") }
                }
            }
        }
    }
    CmpEmpty { visible: root.groups.length === 0; title: "还没有文件夹"
               hint: "原生侧扫描媒体库后会出现在这里"; icon: "folder" }
}
