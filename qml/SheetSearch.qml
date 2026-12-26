import QtQuick 2.15

CmpSheet {
    id: root
    title: "在线搜索"
    panelWidth: 620
    signal playRequested(var item)

    property var results: []
    property string keyword: ""

    Column {
        width: parent.width; height: parent.height
        Row {
            width: parent.width - 32; x: 16; y: 16; spacing: 10
            Rectangle {
                width: parent.width - 100; height: 38; radius: T.radiusMd
                color: T.surface; border.color: T.border; border.width: 0.8
                CmpIcon { name: "search"; size: 17; color: T.inkSub; x: 12
                          anchors.verticalCenter: parent.verticalCenter }
                TextInput {
                    id: input; anchors.left: parent.left; anchors.leftMargin: 38
                    anchors.right: parent.right; anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: T.fontFamily; font.pixelSize: 13.5; color: T.ink
                    onAccepted: root.doSearch()
                    onTextChanged: root.keyword = text
                }
                Text { visible: input.text === ""; text: "搜索歌曲（走 MusicFree 插件的 search）"
                       anchors.left: parent.left; anchors.leftMargin: 38
                       anchors.verticalCenter: parent.verticalCenter
                       font.family: T.fontFamily; font.pixelSize: T.fsSm; color: T.inkFaint }
            }
            CmpChip { label: "搜索"; icon: "search"; selected: true; onClicked: root.doSearch() }
        }
        Flickable {
            width: parent.width; height: parent.height - 80
            contentHeight: col.height; clip: true
            Column {
                id: col; width: parent.width; leftPadding: 12; rightPadding: 12
                Repeater {
                    model: root.results
                    Rectangle {
                        width: col.width - 24; height: 56; radius: T.radiusMd
                        color: "transparent"
                        Row {
                            anchors.fill: parent; spacing: 12
                            CmpCover { size: 38; track: modelData
                                       anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                width: parent.width - 150; anchors.verticalCenter: parent.verticalCenter
                                Text { text: modelData.title || "未知歌曲"; font.family: T.fontFamily
                                       font.pixelSize: 13.5; font.weight: T.fwMedium; color: T.ink
                                       elide: Text.ElideRight; width: parent.width }
                                Text { text: (modelData.artist || "") + " · " + (modelData.album || "")
                                       font.family: T.fontFamily; font.pixelSize: 11.5
                                       color: T.inkSub; elide: Text.ElideRight; width: parent.width }
                            }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.playRequested(modelData) }
                    }
                }
            }
        }
        Text { visible: root.results.length === 0; anchors.centerIn: parent
               text: Sources.descriptors.length === 0
                     ? "请先安装带 search 能力的 MusicFree 插件" : "输入关键词开始搜索"
               font.family: T.fontFamily; font.pixelSize: T.fsSm; color: T.inkFaint }
    }

    function doSearch() {
        if (root.keyword.trim() === "") return
        root.results = Sources.search(root.keyword.trim())
    }
}
