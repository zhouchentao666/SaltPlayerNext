import QtQuick 2.15

Column {
    id: root
    property string title: "还没有内容"
    property string hint: ""
    property string icon: "library"
    anchors.centerIn: parent
    spacing: 6
    CmpIcon { name: root.icon; size: 42; color: T.inkFaint; anchors.horizontalCenter: parent.horizontalCenter }
    Item { width: 1; height: 6 }
    Text { text: root.title; font.family: T.fontFamily; font.pixelSize: T.fsSm
           color: T.inkSub; anchors.horizontalCenter: parent.horizontalCenter }
    Text { text: root.hint; font.family: T.fontFamily; font.pixelSize: T.fsSm
           color: T.inkFaint; anchors.horizontalCenter: parent.horizontalCenter }
}
