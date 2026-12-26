import QtQuick 2.15

Rectangle {
    id: root
    property string label: ""
    property string icon: "info"
    property bool trailing: true
    property bool accent: false
    signal clicked()
    width: parent ? parent.width : 400
    height: 46
    color: hover ? T.hover : "transparent"
    property bool hover: false
    Row {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 14
        CmpIcon { name: root.icon; size: 18; color: root.accent ? T.accent : T.inkSub
                  anchors.verticalCenter: parent.verticalCenter }
        Text { text: root.label; font.family: T.fontFamily; font.pixelSize: T.fsMd
               color: root.accent ? T.accent : T.ink; anchors.verticalCenter: parent.verticalCenter }
        Item { width: 1; height: 1 }
        CmpIcon { visible: root.trailing; name: "chevron"; size: 16; color: T.inkFaint
                  anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { anchors.fill: parent; hoverEnabled: true
        onEntered: root.hover = true; onExited: root.hover = false; onClicked: root.clicked() }
}
