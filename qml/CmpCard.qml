import QtQuick 2.15

Rectangle {
    id: root
    default property alias body: col.data
    radius: T.radiusMd
    color: T.surface
    border.color: T.border
    border.width: 0.8
    clip: true
    Column { id: col; width: parent.width }
}
