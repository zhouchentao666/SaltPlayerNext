import 'package:flutter/material.dart';

import 'acrylic.dart';
import 'library_views.dart';
import 'models.dart';
import 'player.dart';
import 'settings.dart';
import 'sources.dart';
import 'theme.dart';
import 'titlebar.dart';

class PlayerShell extends StatefulWidget {
  const PlayerShell({super.key});

  @override
  State<PlayerShell> createState() => _PlayerShellState();
}

class _PlayerShellState extends State<PlayerShell> {
  final player = PlayerController();
  final sources = SourceController();
  int navIndex = 0;
  bool sidebarCollapsed = false;
  bool showSources = false;
  bool showSearch = false;
  bool showHqBadge = true;
  List<Track> searchResults = const <Track>[];
  final searchText = TextEditingController();
  final sourceText = TextEditingController();
  SourceKind newKind = SourceKind.musicFree;

  /// 侧栏只保留本地音乐与设置；在线音乐能力（搜索 / 音源 / 取链）保留在
  /// 标题栏搜索、主区搜索与「音源管理」里，不再单独占一排导航项。
  static const _nav = <(IconData, String, String)>[
    (Icons.piano_outlined, '歌曲', 'songs'),
    (Icons.album_outlined, '专辑', 'albums'),
    (Icons.mic_none_outlined, '艺术家', 'artists'),
    (Icons.folder_outlined, '文件夹', 'folders'),
    (Icons.library_music_outlined, '音乐库', 'library'),
    (Icons.settings_outlined, '设置', 'settings'),
  ];

  String get _pageKey => _nav[navIndex.clamp(0, _nav.length - 1)].$3;

  @override
  void initState() {
    super.initState();
    player.load();
    sources.refresh();
  }

  @override
  void dispose() {
    player.dispose();
    sources.dispose();
    searchText.dispose();
    sourceText.dispose();
    super.dispose();
  }

  Future<void> _play(Track t) async {
    Track? target = t;
    if (t.path.isEmpty || t.sourceId != null) {
      target = await sources.resolve(t);
      if (target == null) {
        _toast(sources.lastError ?? '取链失败');
        return;
      }
    }
    await player.playTrack(target!);
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: AppTheme.text(12)),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final desktop = Acrylic.isDesktop;
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: SafeArea(
        child: Stack(children: [
          Column(children: [
            AppTitleBar(
              onSearch: () => setState(() => showSearch = !showSearch),
              onToggleSidebar: () => setState(() => sidebarCollapsed = !sidebarCollapsed),
            ),
            Expanded(
              child: Row(children: [
                if (desktop && !sidebarCollapsed) _sidebar(),
                Expanded(child: _contentArea()),
              ]),
            ),
            _playerBar(),
          ]),
          if (showSources) _sourcesSheet(),
          if (showSearch) _searchSheet(),
        ]),
      ),
    );
  }

  // ---------------- 侧边栏 ----------------

  Widget _sidebar() => Container(
        width: AppTheme.sidebarWidth,
        decoration: const BoxDecoration(
          color: AppTheme.sidebarSurface,
          border: Border(right: BorderSide(color: AppTheme.hairline, width: 0.8)),
        ),
        child: Column(children: [
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Row(children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(color: AppTheme.accent, borderRadius: BorderRadius.circular(7)),
                child: const Icon(Icons.graphic_eq, size: 15, color: Colors.white),
              ),
              const Spacer(),
              const Icon(Icons.view_sidebar_outlined, size: 15, color: AppTheme.inkFaint),
            ]),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              itemCount: _nav.length + 1,
              itemBuilder: (c, i) {
                if (i == _nav.length) return _navTile(Icons.playlist_add_outlined, '新建歌单', -1);
                return _navTile(_nav[i].$1, _nav[i].$2, i);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => showSources = !showSources),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: showSources ? AppTheme.accentSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Row(children: [
                  const Icon(Icons.extension_outlined, size: 16, color: AppTheme.accent),
                  const SizedBox(width: 12),
                  Expanded(child: Text('音源管理', style: AppTheme.navItem)),
                  Text('${sources.descriptors.length}', style: AppTheme.meta),
                ]),
              ),
            ),
          ),
        ]),
      );

  Widget _navTile(IconData icon, String label, int index) {
    final active = index == navIndex;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => navIndex = index),
      child: Container(
        height: 40,
        margin: const EdgeInsets.symmetric(vertical: 1),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? AppTheme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(children: [
          if (active)
            Container(
              width: 3,
              height: 18,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(color: AppTheme.accent, borderRadius: BorderRadius.circular(2)),
            )
          else
            const SizedBox(width: 13),
          Icon(icon, size: 17, color: active ? AppTheme.accent : AppTheme.inkSub),
          const SizedBox(width: 12),
          Text(label, style: AppTheme.navItem.copyWith(color: active ? AppTheme.ink : AppTheme.inkSub)),
        ]),
      ),
    );
  }

  // ---------------- 内容区：本地音乐五视图 + 设置 ----------------

  Widget _contentArea() => AnimatedBuilder(
        animation: player,
        builder: (context, _) {
          final lib = player.library;
          final play = (Track t) => _play(t);
          return switch (_pageKey) {
            'settings' => SettingsPage(
                sources: sources,
                showHqBadge: showHqBadge,
                onHqBadgeChanged: (v) => setState(() => showHqBadge = v),
                onOpenSources: () => setState(() => showSources = true),
              ),
            'albums' => AlbumsView(library: lib, onPlay: play),
            'artists' => ArtistsView(library: lib, onPlay: play),
            'folders' => FoldersView(library: lib, onPlay: play),
            'library' => LibraryHomeView(library: lib, onRefresh: () => player.load()),
            _ => SongsView(
                library: lib,
                current: player.current,
                showHqBadge: showHqBadge,
                onPlay: play,
                loopLabel: player.loop.label,
                onLoop: () => player.setLoopMode(
                    LoopMode.values[(player.loop.index + 1) % LoopMode.values.length]),
                onShuffle: () => player.setLoopMode(LoopMode.shuffle),
                onSearch: () => setState(() => showSearch = !showSearch),
              ),
          };
        },
      );

  // ---------------- 播放条 ----------------

  Widget _playerBar() => AnimatedBuilder(
        animation: player,
        builder: (context, _) {
          final t = player.current;
          final total = t?.durationMs ?? 0;
          final pos = player.positionMs.clamp(0, total > 0 ? total : 1);
          return Container(
            height: AppTheme.playerBarHeight,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: const BoxDecoration(
              color: AppTheme.surface,
              border: Border(top: BorderSide(color: AppTheme.hairline, width: 0.8)),
            ),
            child: Row(children: [
              if (t != null)
                CoverArt(t, 46)
              else
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: AppTheme.hover, borderRadius: BorderRadius.circular(9)),
                ),
              const SizedBox(width: 12),
              SizedBox(
                width: 150,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t?.title ?? '未在播放', overflow: TextOverflow.ellipsis, style: AppTheme.title),
                    const SizedBox(height: 3),
                    Text(t?.artist ?? 'SaltPlayerNext', overflow: TextOverflow.ellipsis, style: AppTheme.subtitle),
                  ],
                ),
              ),
              IconButton(icon: const Icon(Icons.skip_previous_rounded, size: 22), onPressed: player.previous),
              IconButton(
                icon: Icon(
                  player.isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded,
                  size: 34,
                  color: AppTheme.accent,
                ),
                onPressed: player.toggle,
              ),
              IconButton(icon: const Icon(Icons.skip_next_rounded, size: 22), onPressed: player.next),
              const SizedBox(width: 8),
              Text(_ms(pos), style: AppTheme.meta),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 2,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                  ),
                  child: Slider(
                    value: pos.toDouble(),
                    max: (total > 0 ? total : 1).toDouble(),
                    onChanged: (v) => player.seekTo(v.toInt()),
                  ),
                ),
              ),
              Text(_ms(total), style: AppTheme.meta),
              const SizedBox(width: 12),
              _qualityMenu(),
              IconButton(icon: const Icon(Icons.volume_up_outlined, size: 18), onPressed: () {}),
              const SizedBox(width: 6),
              _chip(Icons.repeat_one, '', () => player.setLoopMode(
                  LoopMode.values[(player.loop.index + 1) % LoopMode.values.length])),
            ]),
          );
        },
      );

  Widget _chip(IconData icon, String label, VoidCallback onTap) => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppTheme.hover,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.cardBorder),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 15, color: AppTheme.inkSub),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(label, style: AppTheme.navItem.copyWith(fontSize: 12)),
            ],
          ]),
        ),
      );

  Widget _qualityMenu() => PopupMenuButton<Quality>(
        initialValue: sources.quality,
        onSelected: sources.setQuality,
        tooltip: '音质',
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        itemBuilder: (c) => Quality.values
            .map((q) => PopupMenuItem(value: q, height: 34, child: Text(q.label, style: AppTheme.navItem)))
            .toList(growable: false),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(border: Border.all(color: AppTheme.cardBorder), borderRadius: BorderRadius.circular(6)),
          child: Text(sources.quality.label, style: AppTheme.meta.copyWith(fontSize: 11)),
        ),
      );

  String _ms(int ms) {
    final s = ms ~/ 1000;
    return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  // ---------------- 音源管理（在线能力保留） ----------------

  Widget _sourcesSheet() => _overlay(
        title: '音源管理',
        width: 520,
        onClose: () => setState(() => showSources = false),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '应用不内置任何可播放音源。导入 MusicFree 插件或 LX Music 音源脚本后，'
              '脚本在 QuickJS 沙箱中运行（无 WebView），只能经宿主代理发起网络请求。',
              style: AppTheme.subtitle,
            ),
          ),
          Expanded(
            child: sources.descriptors.isEmpty
                ? Center(child: Text('尚未安装音源', style: AppTheme.meta))
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: sources.descriptors.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (c, i) {
                      final d = sources.descriptors[i];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                        leading: Icon(
                          d.kind == SourceKind.lxMusic ? Icons.bolt_outlined : Icons.extension_outlined,
                          size: 20,
                          color: AppTheme.accent,
                        ),
                        title: Text(d.name, style: AppTheme.title),
                        subtitle: Text(
                          '${d.kind.label} · ${d.version.isEmpty ? '无版本' : d.version} · '
                          '${d.canSearch ? '可搜索' : '仅取链'} · ${d.capabilities.length} 项能力',
                          style: AppTheme.subtitle,
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: AppTheme.inkFaint),
                          onPressed: () => sources.remove(d.id),
                        ),
                      );
                    },
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                ...SourceKind.values.map((k) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(k.label, style: AppTheme.text(11)),
                        selected: newKind == k,
                        onSelected: (_) => setState(() => newKind = k),
                      ),
                    )),
              ]),
              const SizedBox(height: 10),
              TextField(
                controller: sourceText,
                maxLines: 3,
                style: AppTheme.text(11),
                decoration: InputDecoration(
                  hintText: '粘贴 .js 脚本内容，或填写订阅地址（由原生侧下载后载入）',
                  hintStyle: AppTheme.meta,
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 10),
              Row(children: [
                if (sources.busy) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                if (sources.lastError != null)
                  Expanded(child: Text(sources.lastError!, style: AppTheme.text(11, color: Colors.redAccent))),
                const Spacer(),
                FilledButton(
                  onPressed: () async {
                    final ok = await sources.install(newKind, sourceText.text.trim());
                    if (ok) {
                      sourceText.clear();
                      _toast('音源已加载');
                    } else {
                      _toast(sources.lastError ?? '加载失败');
                    }
                  },
                  child: Text('导入音源', style: AppTheme.buttonLabel),
                ),
              ]),
            ]),
          ),
        ]),
      );

  // ---------------- 在线搜索（在线能力保留） ----------------

  Widget _searchSheet() => _overlay(
        title: '在线搜索',
        width: 620,
        onClose: () => setState(() => showSearch = false),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: searchText,
                  autofocus: true,
                  style: AppTheme.title,
                  decoration: InputDecoration(
                    hintText: '搜索歌曲（走 MusicFree 插件的 search）',
                    hintStyle: AppTheme.meta,
                    prefixIcon: const Icon(Icons.search, size: 18),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onSubmitted: _doSearch,
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () => _doSearch(searchText.text),
                child: Text('搜索', style: AppTheme.buttonLabel),
              ),
            ]),
          ),
          Expanded(
            child: searchResults.isEmpty
                ? Center(
                    child: Text(
                      sources.searchable.isEmpty ? '请先安装带 search 能力的 MusicFree 插件' : '输入关键词开始搜索',
                      style: AppTheme.meta,
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: searchResults.length,
                    itemBuilder: (c, i) => ListTile(
                      dense: true,
                      leading: CoverArt(searchResults[i], 38),
                      title: Text(searchResults[i].title, style: AppTheme.title),
                      subtitle: Text('${searchResults[i].artist} · ${searchResults[i].album}', style: AppTheme.subtitle),
                      trailing: Text(searchResults[i].durationText, style: AppTheme.meta),
                      onTap: () {
                        final t = searchResults[i];
                        setState(() => showSearch = false);
                        _play(t);
                      },
                    ),
                  ),
          ),
        ]),
      );

  Future<void> _doSearch(String kw) async {
    if (kw.trim().isEmpty) return;
    final r = await sources.search(kw.trim());
    setState(() => searchResults = r);
    if (r.isEmpty) _toast(sources.lastError ?? '没有结果');
  }

  Widget _overlay({
    required String title,
    required double width,
    required VoidCallback onClose,
    required Widget child,
  }) =>
      Positioned.fill(
        child: GestureDetector(
          onTap: onClose,
          child: Container(
            color: const Color(0x22000000),
            alignment: Alignment.center,
            child: GestureDetector(
              onTap: () {},
              child: GlassPanel(
                radius: 18,
                child: SizedBox(
                  width: width,
                  height: 470,
                  child: Column(children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                      child: Row(children: [
                        Text(title, style: AppTheme.text(16, weight: FontWeight.w500)),
                        const Spacer(),
                        IconButton(icon: const Icon(Icons.close, size: 18), onPressed: onClose),
                      ]),
                    ),
                    const Divider(height: 1),
                    Expanded(child: child),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}
