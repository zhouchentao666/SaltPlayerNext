import QtQuick 2.15

CmpSheet {
    id: root
    title: "音源管理"
    panelWidth: 520
    property int newKind: 0
    property string scriptText: ""

    Column {
        width: parent.width; height: parent.height
        Text {
            width: parent.width - 32; x: 16; y: 12
            text: "应用不内置任何可播放音源。导入 MusicFree 插件或 LX Music 音源脚本后，"
                  + "脚本在 QuickJS 沙箱中运行（无 WebView），只能经宿主代理发起网络请求。"
            font.family: T.fontFamily; font.pixelSize: 11.5; color: T.inkSub
            wrapMode: Text.WordWrap
        }
        Flickable {
            width: parent.width; height: parent.height - 210
            contentHeight: listCol.height; clip: true
            Column {
                id: listCol; width: parent.width; leftPadding: 16; rightPadding: 16
                Repeater {
                    model: Sources.descriptors
                    Column {
                        width: listCol.width - 32
                        Rectangle { visible: index > 0; width: parent.width; height: 1; color: T.hairline }
                        Row {
                            width: parent.width; height: 60; spacing: 12
                            CmpIcon { name: "extension"; size: 20; color: T.accent
                                      anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                width: parent.width - 80; anchors.verticalCenter: parent.verticalCenter
                                Text { text: modelData.name || "未命名音源"; font.family: T.fontFamily
                                       font.pixelSize: 13.5; font.weight: T.fwMedium; color: T.ink }
                                Text { text: (modelData.kind || "") + " · " + (modelData.version || "无版本")
                                       font.family: T.fontFamily; font.pixelSize: 11.5; color: T.inkSub }
                            }
                            CmpIconButton { icon: "delete"; iconSize: 17
                                            anchors.verticalCenter: parent.verticalCenter
                                            onClicked: Sources.remove(modelData.id || "") }
                        }
                    }
                }
            }
        }
        Rectangle { width: parent.width; height: 1; color: T.hairline }
        Column {
            width: parent.width; leftPadding: 14; rightPadding: 14; spacing: 10
            Item { width: 1; height: 4 }
            Row {
                spacing: 8
                CmpChip { label: "MusicFree 插件"; selected: root.newKind === 0
                          onClicked: root.newKind = 0 }
                CmpChip { label: "LX Music 音源"; selected: root.newKind === 1
                          onClicked: root.newKind = 1 }
            }
            Rectangle {
                width: parent.width; height: 72; radius: T.radiusMd
                color: T.surface; border.color: T.border; border.width: 0.8
                TextEdit {
                    id: edit; anchors.fill: parent; anchors.margins: 10
                    font.family: T.fontFamily; font.pixelSize: T.fsXs; color: T.ink
                    wrapMode: TextEdit.WrapAnywhere
                    onTextChanged: root.scriptText = text
                }
                Text { visible: edit.text === ""; text: "粘贴 .js 脚本内容（由 QuickJS 宿主载入）"
                       anchors.margins: 10; x: 10; y: 10
                       font.family: T.fontFamily; font.pixelSize: T.fsXs; color: T.inkFaint }
            }
            Row {
                width: parent.width
                Text { visible: Sources.lastError !== ""; text: Sources.lastError
                       font.family: T.fontFamily; font.pixelSize: T.fsXs; color: "#E81123"
                       width: parent.width - 120; elide: Text.ElideRight }
                Item { width: parent.width - 120; height: 1 }
                CmpChip { label: "导入音源"; icon: "add"; selected: true
                          onClicked: { if (Sources.install(root.newKind, root.scriptText)) edit.text = "" } }
            }
        }
    }
}
