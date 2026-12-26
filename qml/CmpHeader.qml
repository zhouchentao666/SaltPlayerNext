import QtQuick 2.15

Item {
    id: root
    property string title: ""
    property int count: -1
    default property alias extra: right.data
    height: 62
    width: parent ? parent.width : 800
    Row {
        anchors.fill: parent
        anchors.leftMargin: 28
        anchors.rightMargin: 24
        spacing: 10
        Text { text: root.title; font.family: T.fontFamily; font.pixelSize: T.fsXl
               font.weight: T.fwMedium; color: T.ink; anchors.verticalCenter: parent.verticalCenter }
        Text { visible: root.count >= 0; text: root.count; font.family: T.fontFamily
               font.pixelSize: T.fsMd; color: T.inkFaint; anchors.verticalCenter: parent.verticalCenter }
        Item { width: 1; height: 1 }
        Row { id: right; anchors.verticalCenter: parent.verticalCenter; spacing: 4 }
    }
}
