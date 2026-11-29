// 全局播放协调器：保证同一时刻只有一个播放器在出声。
// 任何播放器（音乐 / MV / 点播 / 直播 / IPTV）一旦进入 playing 状态就调用 claim，
// 上一个持有者会被自动暂停。播放器销毁时调用 release。
import 'dart:async';
import 'package:media_kit/media_kit.dart';

class PlaybackCoordinator {
  static final PlaybackCoordinator i = PlaybackCoordinator._();
  PlaybackCoordinator._();

  Object? _owner;
  FutureOr<void> Function()? _pause;

  /// [owner] 为持有者标识（通常是 State / 单例本身），[pause] 为抢占时的暂停回调。
  void claim(Object owner, FutureOr<void> Function() pause) {
    final prevOwner = _owner;
    final prevPause = _pause;
    _owner = owner;
    _pause = pause;
    if (prevOwner != null && !identical(prevOwner, owner) && prevPause != null) {
      // 旧播放器可能已销毁，暂停失败直接忽略
      Future.sync(prevPause).catchError((_) {});
    }
  }

  void release(Object owner) {
    if (identical(_owner, owner)) {
      _owner = null;
      _pause = null;
    }
  }

  /// 监听一个 media_kit Player：开始播放即抢占，抢占时 pause 它。
  StreamSubscription<bool> watch(Object owner, Player p) {
    return p.stream.playing.listen((playing) {
      if (playing) claim(owner, () => p.pause());
    });
  }
}
