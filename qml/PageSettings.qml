import QtQuick 2.15

// 设置：点击分类整页切换到子界面（带返回箭头），不在列表下方展开详情。
Item {
    id: root
    property string sub: ""
    property var groupA: [
        { key: "about", label: "SaltPlayerNext", icon: "sparkle" }
    ]
    property var groupB: [
        { key: "appearance", label: "外观",       icon: "palette" },
        { key: "lyric",      label: "歌词",       icon: "lyrics" },
        { key: "engine",     label: "音频引擎",   icon: "engine" },
        { key: "tags",       label: "标签",       icon: "tag" },
        { key: "hotkeys",    label: "键盘快捷键", icon: "keyboard" }
    ]
    property var groupC: [
        { key: "language",   label: "语言",       icon: "language" },
        { key: "a11y",       label: "无障碍",     icon: "a11y" },
        { key: "lab",        label: "实验室",     icon: "lab" },
        { key: "thirdparty", label: "第三方 App", icon: "apps" }
    ]
    function labelOf(k) {
        var all = root.groupA.concat(root.groupB, root.groupC)
        for (var i = 0; i < all.length; i++) if (all[i].key === k) return all[i].label
        return "设置"
    }

    Row {
        id: head; width: parent.width; height: 62
        leftPadding: root.sub === "" ? 28 : 20
        CmpIconButton { visible: root.sub !== ""; icon: "back"; iconSize: 19
                        anchors.verticalCenter: parent.verticalCenter; onClicked: root.sub = "" }
        Item { visible: root.sub !== ""; width: 12; height: 1 }
        Text { text: root.sub === "" ? "设置" : root.labelOf(root.sub)
               font.family: T.fontFamily; font.pixelSize: T.fsXl; font.weight: T.fwMedium
               color: T.ink; anchors.verticalCenter: parent.verticalCenter }
    }

    Flickable {
        anchors.top: head.bottom; anchors.left: parent.left; anchors.right: parent.right
        anchors.bottom: parent.bottom
        contentHeight: flow.height + 40; clip: true
        Column {
            id: flow; anchors.left: parent.left; anchors.leftMargin: 26
            anchors.right: parent.right; anchors.rightMargin: 26
            spacing: 16

            Repeater {
                model: root.sub === "" ? [root.groupA, root.groupB, root.groupC] : []
                CmpCard {
                    width: flow.width
                    Repeater {
                        model: modelData
                        Column {
                            width: parent.width
                            Rectangle { visible: index > 0; width: parent.width - 48; x: 48
                                        height: 1; color: T.hairline }
                            CmpSettingRow { label: modelData.label; icon: modelData.icon
                                            onClicked: root.sub = modelData.key }
                        }
                    }
                }
            }
            CmpCard {
                visible: root.sub !== ""
                width: flow.width
                Column {
                    width: parent.width; leftPadding: 18; rightPadding: 18
                    topPadding: 18; bottomPadding: 18; spacing: 8
                    Text { text: root.labelOf(root.sub); font.family: T.fontFamily
                           font.pixelSize: 15; font.weight: T.fwMedium; color: T.ink }
                    Text { text: root.note(); font.family: T.fontFamily; font.pixelSize: 11.5
                           color: T.inkSub; wrapMode: Text.WordWrap; width: parent.width - 36 }

                    // 各子项内容：可生效的开关立即生效；其余明确标注需原生侧实现。
                    Column {
                        visible: root.sub === "engine"; width: parent.width; spacing: 8
                        Text { text: "默认音质（立即生效）"; font.family: T.fontFamily
                               font.pixelSize: T.fsMd; color: T.ink }
                        Flow {
                            width: parent.width; spacing: 8
                            Repeater {
                                model: ["流畅","标准","高品","无损","Hi-Res"]
                                CmpChip { label: modelData; selected: Sources.quality === index
                                          onClicked: Sources.setQuality(index) }
                            }
                        }
                        Text { text: "解码 / 缓冲由平台原生后端提供，本进程不持有 PCM。"
                               font.family: T.fontFamily; font.pixelSize: T.fsSm; color: T.inkFaint }
                    }
                    Row {
                        visible: root.sub === "tags" || root.sub === "a11y" || root.sub === "lab"
                        width: parent.width; spacing: 12
                        Text { text: root.switchLabel(); font.family: T.fontFamily
                               font.pixelSize: T.fsMd; color: T.ink; anchors.verticalCenter: parent.verticalCenter }
                        Item { width: parent.width - 220; height: 1 }
                        CmpSwitch { anchors.verticalCenter: parent.verticalCenter }
                    }
                    Column {
                        visible: root.sub === "thirdparty"; width: parent.width; spacing: 8
                        Text { text: "MusicFree 插件：search / getMediaSource / getLyric"
                               font.family: T.fontFamily; font.pixelSize: T.fsSm; color: T.inkSub }
                        Text { text: "LX Music 音源：事件驱动 musicUrl 取链"
                               font.family: T.fontFamily; font.pixelSize: T.fsSm; color: T.inkSub }
                        CmpChip { label: "打开音源管理"; icon: "extension"
                                  onClicked: root.openSources() }
                    }
                }
            }
        }
    }

    function note() {
        switch (root.sub) {
        case "about":       return "轻量、原生渲染的跨平台音乐播放器 · 版本 0.1.0。界面由 Qt Quick 自绘，无 WebView / Electron；音源脚本跑在 QuickJS 原生沙箱里。"
        case "appearance":  return "纯白 #FFFFFF 内容区、#F7F8FA 侧边栏、#E6E8EC 描边；全局只用常规 / 中等两档字重，避免合成加粗造成字粗细参差。主题色持久化需原生侧提供。"
        case "lyric":       return "歌词由音源的 getLyric 提供；字号、桌面歌词窗口需平台后端实现。"
        case "engine":      return "音频解码与输出由平台原生后端提供，本进程不持有 PCM 缓冲。"
        case "tags":        return "控制曲目列表里的音质标记显示。"
        case "hotkeys":     return "桌面全局快捷键由原生侧注册；当前仅为约定说明。"
        case "language":    return "界面文案切换需原生侧提供资源与持久化能力。"
        case "a11y":        return "大字体 / 减少动画偏好，需主题层与原生侧接入。"
        case "lab":         return "音源沙箱状态：单 JSRuntime 16 MB 上限，脚本独立 JSContext。"
        default:            return "兼容两套既有音源生态，均不内置可播放音源。"
        }
    }
    function switchLabel() {
        switch (root.sub) {
        case "tags": return "显示 HQ 标记"
        case "a11y": return "大字体（设置页预览）"
        default:     return "显示脚本日志（本次会话）"
        }
    }
    function openSources() { root.sourcesRequested() }
    signal sourcesRequested()
}
