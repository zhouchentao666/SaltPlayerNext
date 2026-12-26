import QtQuick 2.15

// 侧栏只保留本地音乐与设置；在线音乐能力保留在搜索浮层与音源管理里。
Rectangle {
    id: root
    property string current: "songs"
    signal pageSelected(string key)
    signal sourcesRequested()
    width: T.sidebarWidth
    color: T.sidebar
    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: T.hairline }

    property var model: [
        { key: "songs",   label: "歌曲",   icon: "music" },
        { key: "albums",  label: "专辑",   icon: "album" },
        { key: "artists", label: "艺术家", icon: "artist" },
        { key: "folders", label: "文件夹", icon: "folder" },
        { key: "library", label: "音乐库", icon: "library" },
        { key: "settings",label: "设置",   icon: "settings" }
    ]

    Column {
        anchors.fill: parent
        Row {
            width: parent.width; height: 40
            leftPadding: 18; rightPadding: 18
            Rectangle { width: 24; height: 24; radius: 7; color: T.accent
                        anchors.verticalCenter: parent.verticalCenter
                CmpIcon { anchors.centerIn: parent; name: "engine"; size: 14; color: "#FFFFFF" } }
            Item { width: parent.width - 60 - 18; height: 1 }
            CmpIcon { name: "sidebar"; size: 15; color: T.inkFaint; anchors.verticalCenter: parent.verticalCenter }
        }
        Item { width: 1; height: 6 }
        Column {
            width: parent.width
            Repeater {
                model: root.model.length + 1
                Rectangle {
                    width: root.width - 20; height: 40
                    x: 10
                    radius: T.radiusMd
                    color: active ? T.surface : (hover ? T.hover : "transparent")
                    property bool active: index < root.model.length && root.current === root.model[index].key
                    property bool hover: false
                    Row {
                        anchors.fill: parent
                        leftPadding: 12
                        spacing: 12
                        Rectangle {
                            width: 3; height: 18; radius: 2
                            color: active ? T.accent : "transparent"
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        CmpIcon { name: index < root.model.length ? root.model[index].icon : "playlist"
                                  size: 17; color: active ? T.accent : T.inkSub
                                  anchors.verticalCenter: parent.verticalCenter }
                        Text { text: index < root.model.length ? root.model[index].label : "新建歌单"
                               font.family: T.fontFamily; font.pixelSize: 13.5; font.weight: T.fwNormal
                               color: active ? T.ink : T.inkSub; anchors.verticalCenter: parent.verticalCenter }
                    }
                    MouseArea { anchors.fill: parent; hoverEnabled: true
                        onEntered: hover = true; onExited: hover = false
                        onClicked: { if (index < root.model.length) { root.current = root.model[index].key
                                                                     root.pageSelected(root.model[index].key) } } }
                }
            }
        }
    }

    Rectangle {
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        anchors.margins: 10; height: 40; radius: T.radiusMd
        color: T.surface; border.color: T.border; border.width: 1
        Row {
            anchors.fill: parent; leftPadding: 12; rightPadding: 12; spacing: 12
            CmpIcon { name: "extension"; size: 16; color: T.accent; anchors.verticalCenter: parent.verticalCenter }
            Text { text: "音源管理"; font.family: T.fontFamily; font.pixelSize: 13.5
                   color: T.ink; anchors.verticalCenter: parent.verticalCenter }
            Item { width: 1; height: 1 }
            Text { anchors.right: parent.right; anchors.rightMargin: 0; text: Sources.descriptors.length
                   font.family: T.fontFamily; font.pixelSize: T.fsSm; color: T.inkFaint
                   anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.sourcesRequested() }
    }
}
