import 'package:flutter/material.dart';

import 'acrylic.dart';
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
  bool showSources = false;
  bool showSearch = false;
  bool showHqBadge = true;
  List<Track> searchResults = const <Track>[];
  final searchText = TextEditingController();
  final sourceText = TextEditingController();
  SourceKind newKind = SourceKind.musicFree;

  static const int settingsIndex = 11;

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
            ),
            Expanded(
              child: Row(children: [
                if (desktop) _sidebar(),
                Expanded(
                  child: navIndex == settingsIndex
                      ? SettingsPage(
                          sources: sources,
                          showHqBadge: showHqBadge,
                          onHqBadgeChanged: (v) => setState(() => showHqBadge = v),
                          onOpenSources: () => setState(() => showSources = true),
                        )
                      : _mainArea(),
                ),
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

  static const _nav = <(IconData, String)>[
    (Icons.piano_outlined, '歌曲'),
    (Icons.local_fire_department_outlined, '曲风'),
    (Icons.album_outlined, '专辑'),
    (Icons.mic_none_outlined, '艺术家'),
    (Icons.folder_outlined, '文件夹'),
    (Icons.library_music_outlined, '音乐库'),
    (Icons.smart_display_outlined, 'Bilibili'),
    (Icons.radio_outlined, '网易云'),
    (Icons.music_note_outlined, 'QQ 音乐'),
    (Icons.apple_outlined, 'Apple Music'),
    (Icons.audiotrack_outlined, '酷狗音乐'),
    (Icons.settings_outlined, '设置'),
  ];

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

  // ---------------- 主区域 ----------------

  Widget _mainArea() => AnimatedBuilder(
        animation: player,
        builder: (context, _) => Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 20, 24, 8),
            child: Row(children: [
              Text(_nav[navIndex.clamp(0, _nav.length - 1)].$2, style: AppTheme.pageTitle),
              const SizedBox(width: 10),
              Text('${player.library?.total ?? 0}', style: AppTheme.meta.copyWith(fontSize: 14)),
              const Spacer(),
              _toolButton(Icons.check_circle_outline, '多选', () {}),
              _toolButton(Icons.swap_vert, '排序', () {}),
              _toolButton(Icons.search, '搜索', () => setState(() => showSearch = !showSearch)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 6),
            child: Row(children: [
              _chip(Icons.repeat, player.loop.label, () => player.setLoopMode(
                  LoopMode.values[(player.loop.index + 1) % LoopMode.values.length])),
              const SizedBox(width: 8),
              _chip(Icons.compare_arrows, '列表', () {}),
              const SizedBox(width: 8),
              _chip(Icons.shuffle, '随机', () => player.setLoopMode(LoopMode.shuffle)),
            ]),
          ),
          Expanded(child: _trackList()),
        ]),
      );

  Widget _toolButton(IconData icon, String tip, VoidCallback onTap) => Tooltip(
        message: tip,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 18, color: AppTheme.inkSub),
          ),
        ),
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

  Widget _trackList() {
    final lib = player.library;
    if (lib == null) return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    if (lib.total == 0) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.library_music_outlined, size: 42, color: AppTheme.inkFaint),
        const SizedBox(height: 12),
        Text('还没有歌曲', style: AppTheme.subtitle),
        const SizedBox(height: 6),
        Text('原生侧扫描媒体库后会出现在这里', style: AppTheme.meta),
      ]));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      itemCount: lib.keys.length + lib.total,
      itemBuilder: (c, i) {
        int rest = i;
        for (final k in lib.keys) {
          if (rest == 0) return _sectionLetter(k);
          rest--;
          final list = lib.sections[k]!;
          if (rest < list.length) return _trackRow(list[rest]);
          rest -= list.length;
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _sectionLetter(String k) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
        child: Text(k, style: AppTheme.groupLetter),
      );

  Widget _trackRow(Track t) {
    final active = player.current?.id == t.id;
    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.radius),
      onTap: () => _play(t),
      child: Container(
        height: AppTheme.rowHeight,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: active ? AppTheme.accentSoft.withOpacity(0.8) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Row(children: [
          _cover(t, AppTheme.coverSize),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(
                    child: Text(
                      t.title,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.title.copyWith(color: active ? AppTheme.accent : AppTheme.ink),
                    ),
                  ),
                  if (t.hq && showHqBadge) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppTheme.hq.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text('HQ', style: AppTheme.text(9, color: AppTheme.hq, weight: FontWeight.w500)),
                    ),
                  ],
                ]),
                const SizedBox(height: 3),
                Text(
                  t.artist,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.subtitle.copyWith(color: active ? AppTheme.accent.withOpacity(0.75) : AppTheme.inkSub),
                ),
              ],
            ),
          ),
          Expanded(flex: 3, child: Text(t.album, overflow: TextOverflow.ellipsis, style: AppTheme.meta)),
          const SizedBox(width: 12),
          SizedBox(
            width: 46,
            child: Text(
              t.durationText,
              textAlign: TextAlign.right,
              style: AppTheme.meta.copyWith(color: active ? AppTheme.accent : AppTheme.inkFaint),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _cover(Track t, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.ambientBlue.withOpacity(0.85), AppTheme.ambientOrange.withOpacity(0.8)],
          ),
        ),
        child: const Icon(Icons.music_note, size: 18, color: Colors.white70),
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
                _cover(t, 46)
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

  // ---------------- 音源管理 ----------------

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

  // ---------------- 搜索 ----------------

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
                      leading: _cover(searchResults[i], 38),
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
