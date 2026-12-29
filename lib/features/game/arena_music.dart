import 'package:audioplayers/audioplayers.dart';

import 'arenas.dart';

/// آهنگ پس‌زمینه‌ی بازی. جداست تا تست‌ها بدون پخش‌کننده‌ی گوشی اجرا بشن.
abstract class ArenaMusic {
  /// آهنگ [arena] رو پخش می‌کنه؛ اگه همین الان داره پخش می‌شه کاری نمی‌کنه.
  Future<void> play(Arena arena);
  Future<void> pause();
  Future<void> dispose();
}

/// فایل‌ها با tool/make_music.py ساخته شدن.
class DeviceArenaMusic implements ArenaMusic {
  static const double volume = 0.4;

  AudioPlayer? _player;
  Arena? _arena;
  bool _playing = false;

  /// کارها به ترتیب انجام می‌شن که دو تا آهنگ قاطی نشه.
  Future<void> _last = Future.value();

  Future<void> _queue(Future<void> Function() job) =>
      // صدا نباید هیچ‌وقت بازی رو خراب کنه.
      _last = _last.then((_) => job()).catchError((Object _) {});

  @override
  Future<void> play(Arena arena) => _queue(() async {
        var player = _player;
        if (player == null) {
          player = _player = AudioPlayer();
          // آهنگی که کاربر خودش گذاشته قطع نشه.
          await player.setAudioContext(
              AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
                  .build());
          await player.setReleaseMode(ReleaseMode.loop);
        }
        if (_arena != arena) {
          await player.play(AssetSource('music/${arena.name}.ogg'),
              volume: volume);
        } else if (!_playing) {
          await player.resume();
        }
        _arena = arena;
        _playing = true;
      });

  @override
  Future<void> pause() => _queue(() async {
        if (!_playing) return;
        await _player?.pause();
        _playing = false;
      });

  @override
  Future<void> dispose() => _queue(() async => _player?.dispose());
}
