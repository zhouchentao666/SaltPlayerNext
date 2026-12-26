import QtQuick 2.15

Item {
    id: root
    property var stats: Lib.stats
    Connections { target: Lib; function onChanged() { root.stats = Lib.stats } }
    CmpHeader { id: header; title: "音乐库"; count: Lib.total }
    Flickable {
        anchors.top: header.bottom; anchors.left: parent.left; anchors.right: parent.right
        anchors.bottom: parent.bottom
        contentHeight: col.height + 40; clip: true
        Column {
            id: col; anchors.left: parent.left; anchors.leftMargin: 26
            anchors.right: parent.right; anchors.rightMargin: 26
            spacing: 14
            Rectangle {
                width: col.width; height: 120; radius: T.radiusMd
                color: T.surface; border.color: T.border; border.width: 0.8
                Column {
                    anchors.centerIn: parent; spacing: 8
                    CmpIcon { name: "add"; size: 22; color: T.inkFaint
                              anchors.horizontalCenter: parent.horizontalCenter }
                    Text { text: "拖放文件或文件夹到此窗口将自动识别"; font.family: T.fontFamily
                           font.pixelSize: T.fsSm; color: T.inkFaint }
                    Text { text: "拖放识别需原生侧实现（见 PLATFORMS.md）"; font.family: T.fontFamily
                           font.pixelSize: T.fsXs; color: T.inkFaint }
                }
            }
            Rectangle {
                width: col.width; height: 86; radius: T.radiusMd
                color: T.surface; border.color: T.border; border.width: 0.8
                Row {
                    anchors.fill: parent; anchors.leftMargin: 20; anchors.rightMargin: 20
                    Repeater {
                        model: [
                            { k: "歌曲",   v: root.stats.songs || 0 },
                            { k: "专辑",   v: root.stats.albums || 0 },
                            { k: "艺术家", v: root.stats.artists || 0 },
                            { k: "文件夹", v: root.stats.folders || 0 }
                        ]
                        Column {
                            width: parent.width / 4; anchors.verticalCenter: parent.verticalCenter
                            Text { text: modelData.k; font.family: T.fontFamily; font.pixelSize: T.fsSm
                                   color: T.inkFaint }
                            Item { width: 1; height: 6 }
                            Text { text: modelData.v; font.family: T.fontFamily; font.pixelSize: 20
                                   font.weight: T.fwMedium; color: T.ink }
                        }
                    }
                }
            }
            CmpCard {
                width: col.width
                CmpSettingRow { icon: "refresh"; label: "刷新音乐库"; accent: true; trailing: false
                                onClicked: Lib.rescan() }
                Rectangle { width: parent.width - 48; x: 48; height: 1; color: T.hairline }
                CmpSettingRow { icon: "chevron"; label: "自定义文件夹" }
            }
            Text {
                width: col.width
                text: "统计与分组全部由真实扫描结果实时派生；拖放识别、自定义文件夹目录与"
                      + "扫描排除规则（如 DSD .dff/.dsf）需原生侧按 PLATFORMS.md 契约实现。"
                font.family: T.fontFamily; font.pixelSize: T.fsSm; color: T.inkFaint
                wrapMode: Text.WordWrap
            }
        }
    }
}
