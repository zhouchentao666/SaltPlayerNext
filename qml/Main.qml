import QtQuick 2.15
import QtQuick.Window 2.15

Window {
    id: root
    visible: true
    width: 1280
    height: 800
    title: "SaltPlayerNext"
    color: T.surface

    property string page: "songs"
    property bool showSources: false
    property bool showSearch: false
    property string toast: ""

    function pageSource(p) {
        switch (p) {
        case "albums":   return "PageAlbums.qml"
        case "artists":  return "PageArtists.qml"
        case "folders":  return "PageFolders.qml"
        case "library":  return "PageLibrary.qml"
        case "settings": return "PageSettings.qml"
        default:         return "PageSongs.qml"
        }
    }
    function say(s) { root.toast = s; toastTimer.restart() }
    Timer { id: toastTimer; interval: 2200; onTriggered: root.toast = "" }

    // 在线曲目：经 QuickJS 音源宿主取链，再交给平台解码后端（见 PLATFORMS.md）。
    function playRemote(item) {
        var r = Sources.resolve(item)
        if (r.error) { root.say(r.error); return }
        root.say("已取链，等待平台解码后端播放 " + (r.url || ""))
    }

    Column {
        anchors.fill: parent
        CmpTitleBar {
            onSearchRequested: root.showSearch = !root.showSearch
            onSidebarRequested: App.toggleSidebar()
        }
        Row {
            width: parent.width
            height: parent.height - T.titleBarHeight * (App.isDesktop ? 1 : 0) - T.playerBarHeight
            CmpNavPane {
                visible: App.isDesktop && App.sidebarVisible
                height: parent.height
                onPageSelected: function(key) { root.page = key }
                onSourcesRequested: root.showSources = true
            }
            Loader {
                width: parent.width - (App.isDesktop && App.sidebarVisible ? T.sidebarWidth : 0)
                height: parent.height
                source: root.pageSource(root.page)
                onLoaded: {
                    if (item.sourcesRequested !== undefined)
                        item.sourcesRequested.connect(function(){ root.showSources = true })
                    if (item.searchRequested !== undefined)
                        item.searchRequested.connect(function(){ root.showSearch = true })
                }
            }
        }
        CmpPlayerBar { }
    }

    Loader { anchors.fill: parent; active: root.showSources; source: "SheetSources.qml"
        onLoaded: item.closed.connect(function(){ root.showSources = false }) }
    Loader { anchors.fill: parent; active: root.showSearch; source: "SheetSearch.qml"
        onLoaded: { item.closed.connect(function(){ root.showSearch = false })
                    item.playRequested.connect(root.playRemote) } }

    Rectangle {
        visible: root.toast !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: T.playerBarHeight + 16
        width: Math.min(toastText.width + 32, parent.width - 80)
        height: 36; radius: T.radiusSm
        color: "#E81B1D21"
        Text { id: toastText; anchors.centerIn: parent; text: root.toast
               font.family: T.fontFamily; font.pixelSize: T.fsSm; color: "#FFFFFF" }
    }
}
