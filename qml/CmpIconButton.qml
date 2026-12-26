import QtQuick 2.15

Rectangle {
    id: root
    property string icon: "search"
    property string tip: ""
    property color iconColor: T.ink
    property real iconSize: 15
    property bool danger: false
    signal clicked()
    width: 34
    height: 34
    radius: T.radiusSm
    color: hovered ? (danger ? "#E81123" : T.hover) : "transparent"
    property bool hovered: false
    CmpIcon { anchors.centerIn: parent; name: root.icon; size: root.iconSize
              color: root.danger && root.hovered ? "#FFFFFF" : root.iconColor }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: root.hovered = true
        onExited: root.hovered = false
        onClicked: root.clicked()
    }
}
