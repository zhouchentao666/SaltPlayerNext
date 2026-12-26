import QtQuick 2.15

// 自绘 WinUI 风格 ToggleSwitch
Item {
    id: root
    property bool checked: false
    signal toggled(bool value)
    width: 40; height: 22
    Rectangle {
        id: track; anchors.fill: parent; radius: 11
        color: root.checked ? T.accent : T.surface
        border.color: root.checked ? T.accent : T.inkFaint
        border.width: 1.2
        Rectangle {
            width: root.checked ? 12 : 10; height: width; radius: width / 2
            x: root.checked ? 23 : 5; anchors.verticalCenter: parent.verticalCenter
            color: root.checked ? "#FFFFFF" : T.inkSub
            Behavior on width { NumberAnimation { duration: 120 } }
            Behavior on x { NumberAnimation { duration: 120 } }
        }
    }
    MouseArea { anchors.fill: parent; onClicked: { root.checked = !root.checked; root.toggled(root.checked) } }
}
