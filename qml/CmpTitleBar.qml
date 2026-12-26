import QtQuick 2.15

// 自绘标题栏：WinUI 风格的纯白 40px 条 + 状态胶囊 + 工具按钮 + 窗口三按钮。
// 系统标题栏由 main.cpp 的 Qt::FramelessWindowHint 移除；拖动走 QQuickWindow::startSystemMove。
Rectangle {
    id: root
    property bool maximized: false
    signal searchRequested()
    signal sidebarRequested()
    width: parent ? parent.width : 1280
    height: App.isDesktop ? T.titleBarHeight : 0
    visible: App.isDesktop
    color: T.surface
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: T.hairline }

    MouseArea {
        anchors.fill: parent
        propagateComposedEvents: true
        onPressed: { if (App.isDesktop) App.startDrag() }
        onDoubleClicked: App.maximizeOrRestore()
        // 子项按钮自己处理点击，这里只负责空白区拖动
        z: -1
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 9
        Rectangle {
            width: 22; height: 22; radius: 6; color: T.accent
            CmpIcon { anchors.centerIn: parent; name: "engine"; size: 13; color: "#FFFFFF" }
        }
        Text { text: "SaltPlayerNext"; font.family: T.fontFamily; font.pixelSize: T.fsSm
               font.weight: T.fwMedium; color: T.ink; anchors.verticalCenter: parent.verticalCenter }
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Rectangle {
            radius: 20; color: T.hover; height: 24; width: statusRow.width + 18
            Row {
                id: statusRow; anchors.centerIn: parent; spacing: 6
                Rectangle { width: 6; height: 6; radius: 3; color: T.inkFaint; anchors.verticalCenter: parent.verticalCenter }
                Text { text: App.statusText; font.family: T.fontFamily; font.pixelSize: T.fsXs
                       color: T.inkSub; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        CmpIconButton { width: 34; height: T.titleBarHeight; radius: 0; icon: "search"
                        iconColor: T.inkSub; onClicked: root.searchRequested() }
        CmpIconButton { width: 34; height: T.titleBarHeight; radius: 0; icon: "sidebar"
                        iconColor: T.inkSub; onClicked: root.sidebarRequested() }
        CmpIconButton { width: 34; height: T.titleBarHeight; radius: 0; icon: "fullscreen"
                        iconColor: T.inkSub; onClicked: App.maximizeOrRestore() }
        Rectangle { width: 8; height: 1; color: "transparent" }
        CmpIconButton { width: 46; height: T.titleBarHeight; radius: 0; icon: "minimize"; onClicked: App.minimize() }
        CmpIconButton { width: 46; height: T.titleBarHeight; radius: 0; icon: "maximize"; iconSize: 13
                        onClicked: App.maximizeOrRestore() }
        CmpIconButton { width: 46; height: T.titleBarHeight; radius: 0; icon: "close"; danger: true
                        onClicked: App.close() }
    }
}
