import 'package:flutter/foundation.dart';

/// 一首曲目。字段刻意保持扁平，便于直接由各平台 MethodChannel 的 Map 构造，
/// 不做 JSON 序列化层，省掉代码生成与运行时反射开销。
@immutable
class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.path,
    required this.durationMs,
    required this.sectionKey,
    required this.hq,
    this.coverKey,
    this.sourceId,
    this.extra = const <String, dynamic>{},
  });

  final String id;
  final String title;
  final String artist;
  final String album;

  /// 本地路径或平台 content:// / file:// URI。
  final String path;
  final int durationMs;

  /// 分组字母（A-Z 或 '#'），由原生侧按拼音/本地化排序规则给出，
  /// Dart 侧不需要引入拼音库。
  final String sectionKey;

  /// 是否为无损/高解析（截图中橙色 HQ 标）。
  final bool hq;

  /// 封面缓存键；null 时用封面占位渐变，不生成位图。
  final String? coverKey;

  /// 来源音源 id（本地扫描得到时为 null）。取链时要带着它找对应脚本。
  final String? sourceId;

  /// 音源插件返回的原始 musicItem（songmid / hash / albumId ...）。
  /// LX 脚本的 request 事件需要完整 musicInfo，因此原样透传，不做字段裁剪。
  final Map<String, dynamic> extra;

  String get durationText {
    final s = (durationMs / 1000).floor();
    return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  factory Track.fromMap(Map<dynamic, dynamic> m) => Track(
        id: m['id'] as String,
        title: m['title'] as String? ?? '未知歌曲',
        artist: m['artist'] as String? ?? '未知艺术家',
        album: m['album'] as String? ?? '未知专辑',
        path: m['path'] as String,
        durationMs: (m['durationMs'] as num? ?? 0).toInt(),
        sectionKey: (m['sectionKey'] as String? ?? '#').toUpperCase(),
        hq: m['hq'] as bool? ?? false,
        coverKey: m['coverKey'] as String?,
        sourceId: m['sourceId'] as String?,
        extra: Map<String, dynamic>.from(m['extra'] as Map? ?? const {}),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'path': path,
        'durationMs': durationMs,
        'sectionKey': sectionKey,
        'hq': hq,
        'coverKey': coverKey,
        'sourceId': sourceId,
        'extra': extra,
      };
}

/// 媒体库索引：按首字母分组的有序列表 + 扁平播放队列。
@immutable
class LibraryIndex {
  const LibraryIndex(this.sections, this.flat);

  /// 已排序的分组键 -> 曲目列表。
  final Map<String, List<Track>> sections;
  final List<Track> flat;

  int get total => flat.length;
  List<String> get keys => sections.keys.toList();
}

enum LoopMode { listLoop, sequential, shuffle }

enum PlayState { idle, playing, paused, buffering }

extension LoopModeLabel on LoopMode {
  String get label => switch (this) {
        LoopMode.listLoop => '列表循环',
        LoopMode.sequential => '顺序播放',
        LoopMode.shuffle => '随机播放',
      };
}

enum SourceKind { musicFree, lxMusic }

extension SourceKindName on SourceKind {
  String get wire => name;
  String get label => switch (this) {
        SourceKind.musicFree => 'MusicFree 插件',
        SourceKind.lxMusic => 'LX Music 音源',
      };
}

/// 一条音源脚本加载后的能力声明。
@immutable
class SourceDescriptor {
  const SourceDescriptor({
    required this.id,
    required this.kind,
    required this.name,
    required this.capabilities,
    this.version = '',
    this.author = '',
    this.platforms = const <String>[],
    this.qualitys = const <String>[],
  });

  final String id;
  final SourceKind kind;
  final String name;
  final String version;
  final String author;
  final List<String> capabilities;

  /// LX 脚本声明的平台 key（kw/kg/tx/wy/mg/local）。
  final List<String> platforms;

  /// LX 脚本声明的音质（128k/320k/flac/flac24bit）。
  final List<String> qualitys;

  bool get canSearch => capabilities.contains('search');
  bool get canResolve =>
      capabilities.contains('getMediaSource') || capabilities.contains('musicUrl');
  bool get canLyric => capabilities.contains('getLyric') || capabilities.contains('lyric');

  factory SourceDescriptor.fromMap(Map<dynamic, dynamic> m) => SourceDescriptor(
        id: m['id'] as String? ?? '',
        kind: (m['kind'] as String?) == 'lxmusic' ? SourceKind.lxMusic : SourceKind.musicFree,
        name: (m['name'] as String?)?.isNotEmpty == true
            ? m['name'] as String
            : (m['platform'] as String? ?? '未命名音源'),
        version: m['version'] as String? ?? '',
        author: m['author'] as String? ?? '',
        capabilities: (m['capabilities'] as List? ?? const []).map((e) => e.toString()).toList(),
        platforms: (m['platforms'] as List? ?? const []).map((e) => e.toString()).toList(),
        qualitys: (m['qualitys'] as List? ?? const []).map((e) => e.toString()).toList(),
      );
}

/// 音质档位：宿主侧统一值 -> 两种协议各自的取值。
enum Quality { lq, sq, hq, lossless, hires }

extension QualityWire on Quality {
  /// MusicFree getMediaSource 的 quality 参数 / 通用展示名。
  String get label => switch (this) {
        Quality.lq => '流畅',
        Quality.sq => '标准',
        Quality.hq => '高品',
        Quality.lossless => '无损',
        Quality.hires => 'Hi-Res',
      };

  /// LX 音源 request 事件里的 info.type。映射来自 LX 兼容协议。
  String get lxType => switch (this) {
        Quality.lq => '128k',
        Quality.sq => '192k',
        Quality.hq => '320k',
        Quality.lossless => 'flac',
        Quality.hires => 'flac24bit',
      };

  String get mfKey => switch (this) {
        Quality.lq => 'low',
        Quality.sq => 'standard',
        Quality.hq => 'high',
        Quality.lossless => 'super',
        Quality.hires => 'super',
      };
}

