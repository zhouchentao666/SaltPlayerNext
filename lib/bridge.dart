import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'models.dart';

/// Dart 与原生侧的唯一通道。
///
/// 约定（各平台实现见 native/ 目录）：
///   halite/native   MethodChannel
///     initWindow()                     -> void      桌面：无边框/透明/最小尺寸
///     applyAcrylic(map)                -> bool      是否真的启用系统级亚克力
///     scanLibrary()                    -> List<Map> 媒体库（含 sectionKey）
///     setQueue(List<Map>)              -> void      下发播放队列
///     play(String id) / pause() / resume() / stop()
///     seek(int ms) / setVolume(double) / setLoop(String)
///     cover(String coverKey)           -> Uint8List? 按需取封面，不常驻缓存
///   halite/events   EventChannel，推 {type: position|state|track, ...}
class SaltPlayerNextBridge {
  SaltPlayerNextBridge._();

  static const _method = MethodChannel('halite/native');
  static const _events = EventChannel('halite/events');

  static Stream<Map<dynamic, dynamic>> get events =>
      _events.receiveBroadcastStream().map((e) => e as Map<dynamic, dynamic>);

  static Future<T?> _call<T>(String name, [Object? args]) async {
    try {
      return await _method.invokeMethod<T>(name, args);
    } on MissingPluginException {
      // 该平台尚未实现对应能力时降级，而不是崩溃。
      return null;
    } on PlatformException catch (e) {
      debugPrint('halite/$name failed: ${e.code} ${e.message}');
      return null;
    }
  }

  static Future<void> initWindow() => _call('initWindow');

  /// 自定义标题栏的窗口动作。原生侧未实现时走 MissingPluginException 降级，不崩溃。
  static Future<void> minimize() => _call('minimize');
  static Future<void> maximizeOrRestore() => _call('maximizeOrRestore');
  static Future<void> close() => _call('close');
  static Future<void> startDrag() => _call('startDrag');

  /// [tint] 为环境光色（ARGB），[opacity] 为玻璃层不透明度。
  static Future<bool> applyAcrylic({int tint = 0xFFFFFFFF, double opacity = 0.62}) =>
      _call<bool>('applyAcrylic', {'tint': tint, 'opacity': opacity}).then((v) => v ?? false);

  static Future<LibraryIndex> scanLibrary() async {
    final raw = await _call<List<dynamic>>('scanLibrary') ?? const <dynamic>[];
    final flat = raw
        .map((e) => Track.fromMap(e as Map<dynamic, dynamic>))
        .toList(growable: false);
    final sections = <String, List<Track>>{};
    for (final t in flat) {
      (sections[t.sectionKey] ??= <Track>[]).add(t);
    }
    for (final list in sections.values) {
      list.sort((a, b) => a.title.compareTo(b.title));
    }
    final sorted = Map<String, List<Track>>.fromEntries(
      sections.entries.toList()
        ..sort((a, b) {
          if (a.key == '#') return 1;
          if (b.key == '#') return -1;
          return a.key.compareTo(b.key);
        }),
    );
    return LibraryIndex(sorted, flat);
  }

  static Future<void> setQueue(List<Track> queue, {int startIndex = 0}) =>
      _call('setQueue', {'queue': queue.map((t) => t.toMap()).toList(), 'startIndex': startIndex});

  static Future<void> play(String id) => _call('play', {'id': id});
  static Future<void> pause() => _call('pause');
  static Future<void> resume() => _call('resume');
  static Future<void> stop() => _call('stop');
  static Future<void> seek(int ms) => _call('seek', {'ms': ms});
  static Future<void> setVolume(double v) => _call('setVolume', {'v': v});
  static Future<void> setLoop(LoopMode m) => _call('setLoop', {'mode': m.name});

  /// 封面按需读取：调用方负责把字节交给 Image.memory 并控制 imageCache 上限，
  /// 不建立全局封面缓存，避免几十 MB 位图常驻。
  static Future<Uint8List?> cover(String key) => _method
      .invokeMethod<Uint8List>('cover', {'key': key})
      .catchError((_) => null);
}

/// 音源脚本通道，直接对接 native/halite_script.h 的 hs_load / hs_call / hs_unload。
class SourceBridge {
  SourceBridge._();

  static const _ch = MethodChannel('halite/sources');

  static Future<dynamic> _call(String name, [Object? args]) async {
    try {
      return await _ch.invokeMethod<dynamic>(name, args);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      debugPrint('halite/sources/$name failed: ${e.code} ${e.message}');
      return null;
    }
  }

  /// [script] 为用户自行导入的脚本文本，不随应用分发。
  static Future<Map<dynamic, dynamic>?> install(
    SourceKind kind,
    String script,
    String id,
  ) async {
    final r = await _call('install', {'kind': kind.wire, 'script': script, 'id': id});
    return r is Map ? r : null;
  }

  static Future<bool> remove(String id) async =>
      await _call('remove', {'id': id}) == true;

  static Future<List<Map<dynamic, dynamic>>> list() async {
    final r = await _call('list');
    if (r is! List) return const <Map<dynamic, dynamic>>[];
    return r.whereType<Map<dynamic, dynamic>>().toList();
  }

  static Future<dynamic> call(String id, String method, Map<String, dynamic> args) =>
      _call('call', {'id': id, 'method': method, 'args': args});

  static Future<dynamic> search(String id, String keyword, int page) =>
      call(id, 'search', {'keyword': keyword, 'page': page, 'type': 'music'});

  static Future<dynamic> resolve(String id, Track track, Quality q, {String? platform}) =>
      call(id, 'resolve', {
        'source': platform ?? track.extra['source'] ?? 'kw',
        'quality': q.lxType,
        'qualityKey': q.mfKey,
        'musicItem': {
          ...track.extra,
          'id': track.id,
          'title': track.title,
          'name': track.title,
          'artist': track.artist,
          'singer': track.artist,
          'album': track.album,
        },
      });

  static Future<dynamic> lyric(String id, Track track) =>
      call(id, 'lyric', {'musicItem': {...track.extra, 'id': track.id}});
}
