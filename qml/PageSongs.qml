import QtQuick 2.15

Item {
    id: root
    signal searchRequested()
    CmpHeader {
        id: header
        title: "歌曲"; count: Lib.total
        CmpIconButton { icon: "check"; onClicked: {} }
        CmpIconButton { icon: "sort"; onClicked: {} }
        CmpIconButton { icon: "search"; onClicked: root.searchRequested() }
    }
    Row {
        anchors.top: header.bottom
        anchors.left: parent.left; anchors.leftMargin: 26
        spacing: 8
        CmpChip { icon: "repeat"; label: Player.loopLabel; onClicked: Player.cycleLoop() }
        CmpChip { icon: "swap"; label: "列表" }
        CmpChip { icon: "shuffle"; label: "随机"; onClicked: Player.shuffle() }
    }
    Flickable {
        anchors.top: header.bottom; anchors.topMargin: 46
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        contentHeight: col.height
        clip: true
        Column {
            id: col; width: parent.width; leftPadding: 20; rightPadding: 20
            Repeater {
                model: Lib.sections
                Column {
                    width: col.width - 40
                    Text { text: modelData.key; leftPadding: 8; topPadding: 14; bottomPadding: 6
                           font.family: T.fontFamily; font.pixelSize: T.fsMd
                           font.weight: T.fwMedium; color: T.inkSub }
                    Repeater {
                        model: modelData.tracks
                        Rectangle {
                            width: col.width - 40; height: T.rowHeight
                            radius: T.radiusLg
                            color: Player.title === modelData.title ? T.accentSoft : "transparent"
                            Row {
                                anchors.fill: parent; leftPadding: 8; rightPadding: 8; spacing: 12
                                CmpCover { size: T.coverSize; track: modelData
                                           anchors.verticalCenter: parent.verticalCenter }
                                Column {
                                    width: parent.width * 0.28
                                    anchors.verticalCenter: parent.verticalCenter
                                    Row {
                                        spacing: 6
                                        Text { text: modelData.title; font.family: T.fontFamily
                                               font.pixelSize: 13.5; font.weight: T.fwMedium; color: T.ink
                                               elide: Text.ElideRight; width: Math.max(60, parent.width * 0.28 - 40) }
                                        Rectangle { visible: modelData.hq; radius: 3
                                                     color: Qt.alpha(T.hq, 0.12); width: 20; height: 14
                                            Text { anchors.centerIn: parent; text: "HQ"; font.family: T.fontFamily
                                                   font.pixelSize: 9; color: T.hq } }
                                    }
                                    Item { width: 1; height: 3 }
                                    Text { text: modelData.artist; font.family: T.fontFamily
                                           font.pixelSize: 11.5; color: T.inkSub; elide: Text.ElideRight
                                           width: parent.width }
                                }
                                Text { text: modelData.album; font.family: T.fontFamily; font.pixelSize: T.fsSm
                                       color: T.inkFaint; elide: Text.ElideRight
                                       width: parent.width * 0.30; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: modelData.durationMs > 0
                                              ? ("0" + Math.floor(modelData.durationMs/60000)).slice(-2) + ":" +
                                                ("0" + Math.floor(modelData.durationMs/1000)%60).slice(-2)
                                              : "--:--"
                                       font.family: T.fontFamily; font.pixelSize: T.fsSm; color: T.inkFaint
                                       horizontalAlignment: Text.AlignRight; width: 46
                                       anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: Player.play(modelData.id) }
                        }
                    }
                }
            }
        }
    }
    CmpEmpty { visible: Lib.total === 0; title: "还没有歌曲"
               hint: "原生侧扫描媒体库后会出现在这里"; icon: "library" }
}
