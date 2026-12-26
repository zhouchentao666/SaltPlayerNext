import QtQuick 2.15

// 封面占位：渐变 + 自绘音符，不生成位图。原生解码后端提供 cover 字节后
// 可在此处替换为 Image；当前 coverKey 只作为按需取图的键。
Rectangle {
    id: root
    property var track: ({})
    property real size: T.coverSize
    property bool circle: false
    property bool fill: false
    width: fill ? parent.width : size
    height: fill ? parent.height : size
    radius: circle ? width / 2 : (fill ? 0 : T.radiusMd - 1)
    gradient: Gradient {
        orientation: Gradient.Diagonal
        GradientStop { position: 0; color: T.ambientBlue }
        GradientStop { position: 1; color: T.ambientWarm }
    }
    CmpIcon { anchors.centerIn: parent; name: "music"; size: Math.min(width, height) * 0.4
              color: "#CCFFFFFF" }
}
