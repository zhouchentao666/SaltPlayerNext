import QtQuick 2.15

// 居中浮层（WinUI ContentDialog 观感），自绘遮罩与卡片。
Item {
    id: root
    property string title: ""
    property real panelWidth: 520
    property real panelHeight: 470
    default property alias body: bodyCol.data
    signal closed()
    anchors.fill: parent
    z: 100
    Rectangle { anchors.fill: parent; color: "#22000000"
        MouseArea { anchors.fill: parent; onClicked: root.closed() } }
    Rectangle {
        width: Math.min(root.panelWidth, parent.width - 60)
        height: Math.min(root.panelHeight, parent.height - 60)
        anchors.centerIn: parent
        radius: T.radiusLg + 4
        color: T.surface
        border.color: T.border; border.width: 0.8
        clip: true
        Column {
            anchors.fill: parent
            Row {
                width: parent.width; height: 52
                leftPadding: 20; rightPadding: 12
                Text { id: titleText; text: root.title; font.family: T.fontFamily; font.pixelSize: T.fsLg
                       font.weight: T.fwMedium; color: T.ink; anchors.verticalCenter: parent.verticalCenter }
                Item { width: parent.width - 32 - titleText.width; height: 1 }
                CmpIconButton { anchors.verticalCenter: parent.verticalCenter; icon: "close"; iconSize: 16
                                onClicked: root.closed() }
            }
            Rectangle { width: parent.width; height: 1; color: T.hairline }
            Column { id: bodyCol; width: parent.width; height: parent.height - 53 }
        }
    }
}
