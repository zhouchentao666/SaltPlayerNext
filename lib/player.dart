import 'dart:async';

import 'package:flutter/foundation.dart';

import 'bridge.dart';
import 'models.dart';

/// 轻量状态层：单个 ChangeNotifier，无 Provider / BLoC / 依赖注入。
/// 音频解码与进度计时全部在原生侧，Dart 只订阅 4Hz 的事件流，
/// 不持有任何 PCM 缓冲或位图，常驻内存可忽略。
class PlayerController extends ChangeNotifier {
  PlayerController() {
    _sub = SaltPlayerNextBridge.events.listen(_onEvent);
  }

  StreamSubscription<Map<dynamic, dynamic>>? _sub;
  LibraryIndex? library;
  Track? current;
  PlayState state = PlayState.idle;
  LoopMode loop = LoopMode.listLoop;
  int positionMs = 0;
  double volume = 1.0;

  bool get hasLibrary => library != null && library!.total > 0;
  bool get isPlaying => state == PlayState.playing;

  Future<void> load() async {
    library = await SaltPlayerNextBridge.scanLibrary();
    notifyListeners();
  }

  void _onEvent(Map<dynamic, dynamic> e) {
    switch (e['type']) {
      case 'position':
        positionMs = (e['ms'] as num).toInt();
        break;
      case 'state':
        state = PlayState.values.byName(e['value'] as String? ?? 'idle');
        break;
      case 'track':
        final id = e['id'] as String?;
        if (id != null && library != null) {
          for (final t in library!.flat) {
            if (t.id == id) current = t;
          }
        }
        break;
    }
    notifyListeners();
  }

  Future<void> playTrack(Track t) async {
    if (library == null) return;
    current = t;
    positionMs = 0;
    state = PlayState.buffering;
    notifyListeners();
    await SaltPlayerNextBridge.setQueue(library!.flat, startIndex: library!.flat.indexOf(t));
    await SaltPlayerNextBridge.setLoop(loop);
    await SaltPlayerNextBridge.play(t.id);
  }

  Future<void> toggle() async {
    if (isPlaying) {
      await SaltPlayerNextBridge.pause();
    } else {
      await SaltPlayerNextBridge.resume();
    }
  }

  Future<void> next() async {
    if (library == null || current == null) return;
    final list = library!.flat;
    final i = list.indexOf(current!);
    await playTrack(list[(i + 1) % list.length]);
  }

  Future<void> previous() async {
    if (library == null || current == null) return;
    final list = library!.flat;
    final i = list.indexOf(current!);
    await playTrack(list[(i - 1 + list.length) % list.length]);
  }

  Future<void> setLoopMode(LoopMode m) async {
    loop = m;
    notifyListeners();
    await SaltPlayerNextBridge.setLoop(m);
  }

  Future<void> seekTo(int ms) => SaltPlayerNextBridge.seek(ms);
  Future<void> setVolumeTo(double v) async {
    volume = v.clamp(0.0, 1.0);
    notifyListeners();
    await SaltPlayerNextBridge.setVolume(volume);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
