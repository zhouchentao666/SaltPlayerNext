import QtQuick 2.15

Rectangle {
    id: root
    property string label: ""
    property string icon: ""
    property bool selected: false
    signal clicked()
    height: 32
    width: row.width + 24
    radius: 16
    color: selected ? T.accentSoft : T.hover
    border.color: selected ? T.accent : T.border
    border.width: 0.8
    Row {
        id: row; anchors.centerIn: parent; spacing: 6
        CmpIcon { visible: root.icon !== ""; name: root.icon; size: 15
                  color: selected ? T.accent : T.inkSub; anchors.verticalCenter: parent.verticalCenter }
        Text { visible: root.label !== ""; text: root.label; font.family: T.fontFamily
               font.pixelSize: T.fsSm; color: selected ? T.accent : T.ink
               anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
