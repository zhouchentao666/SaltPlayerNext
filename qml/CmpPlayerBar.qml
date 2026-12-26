import QtQuick 2.15

Rectangle {
    id: root
    width: parent ? parent.width : 1000
    height: T.playerBarHeight
    color: T.surface
    Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: T.hairline }

    function ms(v) {
        if (!v || v <= 0) return "--:--"
        var s = Math.floor(v / 1000)
        return ("0" + Math.floor(s / 60)).slice(-2) + ":" + ("0" + (s % 60)).slice(-2)
    }

    Row {
        anchors.fill: parent
        anchors.leftMargin: 20; anchors.rightMargin: 20
        spacing: 12
        CmpCover { size: 46; track: ({}); anchors.verticalCenter: parent.verticalCenter }
        Column {
            width: 150; anchors.verticalCenter: parent.verticalCenter
            Text { text: Player.title; font.family: T.fontFamily; font.pixelSize: 13.5
                   font.weight: T.fwMedium; color: T.ink; elide: Text.ElideRight; width: parent.width }
            Item { width: 1; height: 3 }
            Text { text: Player.artist; font.family: T.fontFamily; font.pixelSize: 11.5
                   color: T.inkSub; elide: Text.ElideRight; width: parent.width }
        }
        CmpIconButton { icon: "prev"; iconSize: 18; anchors.verticalCenter: parent.verticalCenter
                        onClicked: Player.previous() }
        CmpIconButton { icon: Player.playing ? "pause" : "play"; iconSize: 26; iconColor: T.accent
                        width: 38; height: 38; anchors.verticalCenter: parent.verticalCenter
                        onClicked: Player.toggle() }
        CmpIconButton { icon: "next"; iconSize: 18; anchors.verticalCenter: parent.verticalCenter
                        onClicked: Player.next() }
        Text { text: root.ms(Player.positionMs); font.family: T.fontFamily; font.pixelSize: T.fsSm
               color: T.inkFaint; anchors.verticalCenter: parent.verticalCenter }
        Item {
            width: Math.max(40, parent.width - 620); height: 30; anchors.verticalCenter: parent.verticalCenter
            Rectangle { width: parent.width; height: 3; radius: 2; color: T.border
                        anchors.verticalCenter: parent.verticalCenter
                Rectangle { width: parent.width * (Player.durationMs > 0
                                    ? Math.min(1, Player.positionMs / Player.durationMs) : 0)
                            height: 3; radius: 2; color: T.accent }
            }
            Rectangle { width: 10; height: 10; radius: 5; color: T.accent
                        x: (parent.width - 10) * (Player.durationMs > 0
                            ? Math.min(1, Player.positionMs / Player.durationMs) : 0)
                        anchors.verticalCenter: parent.verticalCenter }
            MouseArea { anchors.fill: parent; onClicked: {
                var p = mouseX / width
                Player.seek(Math.round(p * Player.durationMs)) } }
        }
        Text { text: root.ms(Player.durationMs); font.family: T.fontFamily; font.pixelSize: T.fsSm
               color: T.inkFaint; anchors.verticalCenter: parent.verticalCenter }
        CmpChip { label: ["流畅","标准","高品","无损","Hi-Res"][Sources.quality]; selected: false
                  anchors.verticalCenter: parent.verticalCenter
                  onClicked: Sources.setQuality((Sources.quality + 1) % 5) }
        CmpIconButton { icon: "volume"; iconSize: 17; anchors.verticalCenter: parent.verticalCenter }
        CmpChip { icon: "repeat"; label: "" ; anchors.verticalCenter: parent.verticalCenter
                  onClicked: Player.cycleLoop() }
    }
}
