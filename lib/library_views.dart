import 'package:flutter/material.dart';

import 'models.dart';
import 'theme.dart';

/// 本地音乐视图集合。
///
/// 所有数据**只**来自 PlayerController.library（原生侧扫描结果），
/// 没有任何内置/示例曲目；库为 null 显示载入态，空库显示空态。
/// 专辑 / 艺术家 / 文件夹分组在 Dart 侧由 flat 列表现算，不引入状态管理库。

class MediaGroup {
  const MediaGroup(this.name, this.tracks);

  final String name;
  final List<Track> tracks;

  int get count => tracks.length;
  Track get first => tracks.first;
}

List<MediaGroup> groupTracks(LibraryIndex lib, String Function(Track) keyOf) {
  final map = <String, List<Track>>{};
  for (final t in lib.flat) {
    final k = keyOf(t).trim().isEmpty ? '未知' : keyOf(t).trim();
    (map[k] ??= <Track>[]).add(t);
  }
  final groups = map.entries.map((e) => MediaGroup(e.key, e.value)).toList()
    ..sort((a, b) => a.name.compareTo(b.name));
  return groups;
}

class LibraryStats {
  const LibraryStats(this.songs, this.albums, this.artists, this.folders);

  final int songs;
  final int albums;
  final int artists;
  final int folders;

  factory LibraryStats.of(LibraryIndex lib) => LibraryStats(
        lib.total,
        groupTracks(lib, (t) => t.album).length,
        groupTracks(lib, (t) => t.artist).length,
        groupTracks(lib, folderOf).length,
      );
}

/// 文件夹名取本地路径的父目录最后一段，兼容 / 与 \ 两种分隔。
String folderOf(Track t) {
  final p = t.path.replaceAll('\\', '/');
  final parts = p.split('/')..removeLast();
  return parts.isEmpty ? '未知文件夹' : parts.last;
}

/// 封面占位：不生成位图，只用设计令牌里的渐变。
/// 原生侧提供 cover() 后可按 coverKey 换成 Image.memory。
class CoverArt extends StatelessWidget {
  const CoverArt(this.track, this.size, {super.key, this.circle = false, this.radius = 9, this.fill = false});

  final Track track;
  final double size;
  final bool circle;
  final double radius;

  /// 填满父容器（专辑网格用），size 只用于决定图标尺寸。
  final bool fill;

  @override
  Widget build(BuildContext context) => Container(
        width: fill ? double.infinity : size,
        height: fill ? double.infinity : size,
        decoration: BoxDecoration(
          borderRadius: circle ? BorderRadius.circular(size / 2) : BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.ambientBlue.withOpacity(0.85),
              AppTheme.ambientOrange.withOpacity(0.8),
            ],
          ),
        ),
        child: Icon(Icons.music_note, size: size * 0.4, color: Colors.white70),
      );
}

Widget emptyView(String title, String hint, IconData icon) => Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 42, color: AppTheme.inkFaint),
        const SizedBox(height: 12),
        Text(title, style: AppTheme.subtitle),
        const SizedBox(height: 6),
        Text(hint, style: AppTheme.meta),
      ]),
    );

Widget loadingView() => const Center(child: CircularProgressIndicator(strokeWidth: 2));

Widget pageHeader(String title, int count, {List<Widget> actions = const <Widget>[]}) => Padding(
      padding: const EdgeInsets.fromLTRB(28, 20, 24, 12),
      child: Row(children: [
        Text(title, style: AppTheme.pageTitle),
        const SizedBox(width: 10),
        Text('$count', style: AppTheme.meta.copyWith(fontSize: 14)),
        const Spacer(),
        ...actions,
      ]),
    );

// ---------------- 歌曲：按 sectionKey 分组的列表 ----------------

class SongsView extends StatelessWidget {
  const SongsView({
    super.key,
    required this.library,
    required this.current,
    required this.showHqBadge,
    required this.onPlay,
    required this.loopLabel,
    required this.onLoop,
    required this.onShuffle,
    required this.onSearch,
  });

  final LibraryIndex? library;
  final Track? current;
  final bool showHqBadge;
  final ValueChanged<Track> onPlay;
  final String loopLabel;
  final VoidCallback onLoop;
  final VoidCallback onShuffle;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final lib = library;
    if (lib == null) return loadingView();
    if (lib.total == 0) {
      return emptyView('还没有歌曲', '原生侧扫描媒体库后会出现在这里', Icons.library_music_outlined);
    }
    return Column(children: [
      pageHeader('歌曲', lib.total, actions: [
        _HeaderIcon(Icons.check_circle_outline, '多选', () {}),
        _HeaderIcon(Icons.swap_vert, '排序', () {}),
        _HeaderIcon(Icons.search, '搜索', onSearch),
      ]),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 6),
        child: Row(children: [
          _Pill(Icons.repeat, loopLabel, onLoop),
          const SizedBox(width: 8),
          const _Pill(Icons.compare_arrows, '列表', null),
          const SizedBox(width: 8),
          _Pill(Icons.shuffle, '随机', onShuffle),
        ]),
      ),
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          itemCount: lib.keys.length + lib.total,
          itemBuilder: (c, i) {
            int rest = i;
            for (final k in lib.keys) {
              if (rest == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
                  child: Text(k, style: AppTheme.groupLetter),
                );
              }
              rest--;
              final list = lib.sections[k]!;
              if (rest < list.length) return _SongRow(list[rest], current, showHqBadge, onPlay);
              rest -= list.length;
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    ]);
  }
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon(this.icon, this.tip, this.onTap);

  final IconData icon;
  final String tip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tip,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(8), child: Icon(icon, size: 18, color: AppTheme.inkSub)),
        ),
      );
}

class _Pill extends StatelessWidget {
  const _Pill(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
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
}

class _SongRow extends StatelessWidget {
  const _SongRow(this.track, this.current, this.showHqBadge, this.onPlay);

  final Track track;
  final Track? current;
  final bool showHqBadge;
  final ValueChanged<Track> onPlay;

  @override
  Widget build(BuildContext context) {
    final active = current?.id == track.id;
    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.radius),
      onTap: () => onPlay(track),
      child: Container(
        height: AppTheme.rowHeight,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: active ? AppTheme.accentSoft.withOpacity(0.8) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Row(children: [
          CoverArt(track, AppTheme.coverSize),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(
                    track.title,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.title.copyWith(color: active ? AppTheme.accent : AppTheme.ink),
                  ),
                ),
                if (track.hq && showHqBadge) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(color: AppTheme.hq.withOpacity(0.12), borderRadius: BorderRadius.circular(3)),
                    child: Text('HQ', style: AppTheme.text(9, color: AppTheme.hq, weight: FontWeight.w500)),
                  ),
                ],
              ]),
              const SizedBox(height: 3),
              Text(
                track.artist,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.subtitle.copyWith(color: active ? AppTheme.accent.withOpacity(0.75) : AppTheme.inkSub),
              ),
            ]),
          ),
          Expanded(flex: 3, child: Text(track.album, overflow: TextOverflow.ellipsis, style: AppTheme.meta)),
          const SizedBox(width: 12),
          SizedBox(
            width: 46,
            child: Text(
              track.durationText,
              textAlign: TextAlign.right,
              style: AppTheme.meta.copyWith(color: active ? AppTheme.accent : AppTheme.inkFaint),
            ),
          ),
        ]),
      ),
    );
  }
}

// ---------------- 专辑：封面网格 ----------------

class AlbumsView extends StatelessWidget {
  const AlbumsView({super.key, required this.library, required this.onPlay});

  final LibraryIndex? library;
  final ValueChanged<Track> onPlay;

  @override
  Widget build(BuildContext context) {
    final lib = library;
    if (lib == null) return loadingView();
    final groups = groupTracks(lib, (t) => t.album);
    if (groups.isEmpty) return emptyView('还没有专辑', '原生侧扫描媒体库后会出现在这里', Icons.album_outlined);
    return Column(children: [
      pageHeader('专辑', groups.length),
      Expanded(
        child: LayoutBuilder(builder: (context, box) {
          final cols = (box.maxWidth / 220).floor().clamp(2, 6);
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(26, 4, 26, 20),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 18,
              mainAxisSpacing: 20,
              childAspectRatio: 0.78,
            ),
            itemCount: groups.length,
            itemBuilder: (c, i) => _AlbumCard(groups[i], onPlay),
          );
        }),
      ),
    ]);
  }
}

class _AlbumCard extends StatefulWidget {
  const _AlbumCard(this.group, this.onPlay);

  final MediaGroup group;
  final ValueChanged<Track> onPlay;

  @override
  State<_AlbumCard> createState() => _AlbumCardState();
}

class _AlbumCardState extends State<_AlbumCard> {
  bool hover = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
        onEnter: (_) => setState(() => hover = true),
        onExit: (_) => setState(() => hover = false),
        child: GestureDetector(
          onTap: () => widget.onPlay(widget.group.first),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: LayoutBuilder(builder: (context, box) => Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.hover,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: hover ? AppTheme.accent : AppTheme.cardBorder, width: 0.8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: CoverArt(widget.group.first, box.maxHeight, radius: 0, fill: true),
                  )),
            ),
            const SizedBox(height: 8),
            Text(widget.group.name, overflow: TextOverflow.ellipsis, style: AppTheme.title),
            const SizedBox(height: 3),
            Row(children: [
              Text('${widget.group.count} 首歌曲', style: AppTheme.meta),
              const Spacer(),
              Expanded(
                child: Text(
                  widget.group.first.artist,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: AppTheme.meta,
                ),
              ),
            ]),
          ]),
        ),
      );
}

// ---------------- 艺术家：圆形头像网格 ----------------

class ArtistsView extends StatelessWidget {
  const ArtistsView({super.key, required this.library, required this.onPlay});

  final LibraryIndex? library;
  final ValueChanged<Track> onPlay;

  @override
  Widget build(BuildContext context) {
    final lib = library;
    if (lib == null) return loadingView();
    final groups = groupTracks(lib, (t) => t.artist);
    if (groups.isEmpty) return emptyView('还没有艺术家', '原生侧扫描媒体库后会出现在这里', Icons.mic_none_outlined);
    return Column(children: [
      pageHeader('艺术家', groups.length),
      Expanded(
        child: LayoutBuilder(builder: (context, box) {
          final cols = (box.maxWidth / 220).floor().clamp(2, 5);
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(26, 4, 26, 20),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 3.4,
            ),
            itemCount: groups.length,
            itemBuilder: (c, i) => _ArtistTile(groups[i], onPlay),
          );
        }),
      ),
    ]);
  }
}

class _ArtistTile extends StatelessWidget {
  const _ArtistTile(this.group, this.onPlay);

  final MediaGroup group;
  final ValueChanged<Track> onPlay;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => onPlay(group.first),
        child: Row(children: [
          CoverArt(group.first, 44, circle: true),
          const SizedBox(width: 12),
          Expanded(
            child: Text(group.name, overflow: TextOverflow.ellipsis, style: AppTheme.settingsRow),
          ),
        ]),
      );
}

// ---------------- 文件夹：分组卡片行 ----------------

class FoldersView extends StatelessWidget {
  const FoldersView({super.key, required this.library, required this.onPlay});

  final LibraryIndex? library;
  final ValueChanged<Track> onPlay;

  @override
  Widget build(BuildContext context) {
    final lib = library;
    if (lib == null) return loadingView();
    final groups = groupTracks(lib, folderOf);
    if (groups.isEmpty) return emptyView('还没有文件夹', '原生侧扫描媒体库后会出现在这里', Icons.folder_outlined);
    return Column(children: [
      pageHeader('文件夹', groups.length),
      Expanded(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(26, 4, 26, 20),
          itemCount: groups.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (c, i) => _FolderRow(groups[i], onPlay),
        ),
      ),
    ]);
  }
}

class _FolderRow extends StatelessWidget {
  const _FolderRow(this.group, this.onPlay);

  final MediaGroup group;
  final ValueChanged<Track> onPlay;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => onPlay(group.first),
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.cardBorder, width: 0.8),
          ),
          child: Row(children: [
            const Icon(Icons.folder_outlined, size: 20, color: AppTheme.inkSub),
            const SizedBox(width: 14),
            Expanded(child: Text(group.name, overflow: TextOverflow.ellipsis, style: AppTheme.settingsRow)),
            Text('${group.count} 首歌曲', style: AppTheme.meta),
            const SizedBox(width: 10),
            const Icon(Icons.chevron_right, size: 16, color: AppTheme.inkFaint),
          ]),
        ),
      );
}

// ---------------- 音乐库：统计 / 刷新 / 自定义文件夹 ----------------

class LibraryHomeView extends StatelessWidget {
  const LibraryHomeView({super.key, required this.library, required this.onRefresh});

  final LibraryIndex? library;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final lib = library;
    final stats = lib == null ? null : LibraryStats.of(lib);
    return Column(children: [
      pageHeader('音乐库', lib?.total ?? 0),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(26, 4, 26, 24),
          children: [
            // 拖放区只画提示边框；实际拖放识别由原生侧实现（见 PLATFORMS.md）。
            Container(
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.cardBorder, width: 0.8),
              ),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.add_to_drive_outlined, size: 22, color: AppTheme.inkFaint),
                  const SizedBox(height: 8),
                  Text(
                    lib == null ? '正在读取媒体库…' : '拖放文件或文件夹到此窗口将自动识别',
                    style: AppTheme.meta,
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            _Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
                child: Row(children: [
                  _Stat('歌曲', lib?.total ?? 0),
                  _Stat('专辑', stats?.albums ?? 0),
                  _Stat('艺术家', stats?.artists ?? 0),
                  _Stat('文件夹', stats?.folders ?? 0),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            _Card(
              child: Column(children: [
                _ActionRow(
                  icon: Icons.refresh,
                  label: '刷新音乐库',
                  accent: true,
                  onTap: onRefresh,
                ),
                const Padding(padding: EdgeInsets.only(left: 48), child: Divider(height: 1)),
                const _ActionRow(icon: Icons.chevron_right, label: '自定义文件夹', trailing: true),
              ]),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                '统计与分组全部由原生侧扫描结果实时派生；拖放识别、自定义文件夹目录与扫描排除规则'
                '需原生侧按 native/PLATFORMS.md 契约实现。',
                style: AppTheme.meta,
              ),
            ),
          ],
        ),
      ),
    ]);
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: AppTheme.meta),
          const SizedBox(height: 6),
          Text('$value', style: AppTheme.pageTitle.copyWith(fontSize: 20)),
        ]),
      );
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.cardBorder, width: 0.8),
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      );
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.icon, required this.label, this.accent = false, this.trailing = false, this.onTap});

  final IconData icon;
  final String label;
  final bool accent;
  final bool trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              Icon(icon, size: 18, color: accent ? AppTheme.accent : AppTheme.inkSub),
              const SizedBox(width: 14),
              Expanded(
                child: Text(label, style: AppTheme.settingsRow.copyWith(color: accent ? AppTheme.accent : AppTheme.ink)),
              ),
              if (trailing) const Icon(Icons.chevron_right, size: 16, color: AppTheme.inkFaint),
            ]),
          ),
        ),
      );
}
