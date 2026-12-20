import 'package:flutter/foundation.dart';

import 'bridge.dart';
import 'models.dart';

/// 音源层：把两套脚本协议收敛成「搜索 → 曲目 → 取链 → 交给播放器」一条流水线。
///
/// 关键差异在这里被抹平：
///  - MusicFree 插件：能 search，getMediaSource 返回 {url, headers}
///  - LX Music 音源：协议里没有 search，只负责按 musicInfo 取直链（musicUrl）
/// 所以搜索只走 MusicFree/自建搜索源，取链按「曲目的源 → 有能力且声明了对应平台的源」依次尝试，
/// 任一失败静默回落，不会让一首歌播不了。
class SourceController extends ChangeNotifier {
  List<SourceDescriptor> descriptors = const <SourceDescriptor>[];
  Quality quality = Quality.hq;
  bool busy = false;
  String? lastError;

  List<SourceDescriptor> get searchable =>
      descriptors.where((d) => d.canSearch).toList(growable: false);
  List<SourceDescriptor> get resolvable =>
      descriptors.where((d) => d.canResolve).toList(growable: false);

  Future<void> refresh() async {
    final raw = await SourceBridge.list();
    descriptors = raw.map(SourceDescriptor.fromMap).toList(growable: false);
    notifyListeners();
  }

  Future<bool> install(SourceKind kind, String script) async {
    busy = true;
    lastError = null;
    notifyListeners();
    // id 只用于本进程内索引；生产版由原生侧用脚本 SHA-256 前 12 位生成。
    final id = 'src_${script.length}_${script.hashCode.abs()}';
    final r = await SourceBridge.install(kind, script, id);
    busy = false;
    if (r == null || r['error'] != null) {
      lastError = r?['error']?.toString() ?? '音源加载失败';
      notifyListeners();
      return false;
    }
    await refresh();
    return true;
  }

  Future<void> remove(String id) async {
    await SourceBridge.remove(id);
    await refresh();
  }

  Future<void> setQuality(Quality q) async {
    quality = q;
    notifyListeners();
  }

  /// 聚合搜索：按音源顺序合并，保留每一条的原始字段供取链使用。
  Future<List<Track>> search(String keyword, {int page = 1}) async {
    final out = <Track>[];
    for (final d in searchable) {
      final r = await SourceBridge.search(d.id, keyword, page);
      if (r is Map) {
        if (r['error'] != null) {
          lastError = r['error'].toString();
          continue;
        }
        final data = r['data'];
        if (data is List) {
          for (final item in data) {
            if (item is Map) out.add(_toTrack(item, d.id));
          }
        }
      } else if (r is List) {
        for (final item in r) {
          if (item is Map) out.add(_toTrack(item, d.id));
        }
      }
    }
    lastError = null;
    notifyListeners();
    return out;
  }

  /// 取链成功返回带真实 url 的新 Track；全部失败返回 null（由 UI 提示，不静默假播）。
  Future<Track?> resolve(Track t, {String? platform}) async {
    final order = <SourceDescriptor>[
      ...descriptors.where((d) => d.id == t.sourceId && d.canResolve),
      ...resolvable.where((d) => d.id != t.sourceId),
    ];
    for (final d in order) {
      // LX 脚本声明了平台白名单时，跳过平台不匹配的源，避免无谓取链。
      if (d.kind == SourceKind.lxMusic &&
          d.platforms.isNotEmpty &&
          platform != null &&
          !d.platforms.contains(platform)) {
        continue;
      }
      final r = await SourceBridge.resolve(d.id, t, quality, platform: platform);
      if (r is Map && r['url'] is String && (r['url'] as String).isNotEmpty) {
        return _withUrl(t, r['url'] as String, d.id, r);
      }
    }
    lastError = '没有音源能解析这首歌曲的播放地址';
    notifyListeners();
    return null;
  }

  Track _withUrl(Track t, String url, String sourceId, Map<dynamic, dynamic> r) => Track(
        id: t.id,
        title: t.title,
        artist: t.artist,
        album: t.album,
        path: url,
        durationMs: t.durationMs,
        sectionKey: t.sectionKey,
        hq: quality == Quality.lossless || quality == Quality.hires || t.hq,
        coverKey: t.coverKey,
        sourceId: sourceId,
        extra: {
          ...t.extra,
          if (r['headers'] is Map) 'headers': Map<String, dynamic>.from(r['headers'] as Map),
        },
      );

  /// MusicFree 的 IMusicItem -> SaltPlayerNext Track。原始字段全部留在 extra 里，
  /// 这样 LX 脚本需要 songmid / hash 等平台专属 id 时不会被裁掉。
  Track _toTrack(Map<dynamic, dynamic> m, String sourceId) {
    final title = m['title']?.toString() ?? '未知歌曲';
    final c = title.isNotEmpty ? title.codeUnitAt(0) : 35;
    final key = (c >= 65 && c <= 90) || (c >= 97 && c <= 122)
        ? title[0].toUpperCase()
        : '#';
    final duration = (m['duration'] as num? ?? 0).toInt();
    final qualities = m['qualities'];
    return Track(
      id: m['id']?.toString() ?? title,
      title: title,
      artist: m['artist']?.toString() ?? '未知艺术家',
      album: m['album']?.toString() ?? '',
      path: m['url']?.toString() ?? '',
      durationMs: duration > 0 && duration < 10000 ? duration * 1000 : 0,
      sectionKey: key,
      hq: qualities is Map && (qualities.containsKey('super') || qualities.containsKey('high')),
      coverKey: m['artwork']?.toString(),
      sourceId: sourceId,
      extra: Map<String, dynamic>.from(m),
    );
  }
}
