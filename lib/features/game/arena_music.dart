import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import 'arenas.dart';

/// آهنگ پس‌زمینه‌ی بازی. جداست تا تست‌ها بدون پخش‌کننده‌ی گوشی اجرا بشن.
abstract class ArenaMusic {
  /// آهنگ [arena] رو پخش می‌کنه؛ اگه همین الان داره پخش می‌شه کاری نمی‌کنه.
  Future<void> play(Arena arena);

  /// موزیک مسابقه‌ی رنک؛ با [restart] از اول (شروع مسابقه‌ی تازه).
  Future<void> playBattle({bool restart = false});
  Future<void> pause();
  Future<void> dispose();
}

/// فایل‌ها با tool/make_music.py ساخته شدن: اول و آخرشون محو می‌شه و تکرار
/// بعدی روی پایان قبلی شروع می‌شه. تکرار خودکار پخش‌کننده مکث می‌انداخت، برای
/// همین دو تا پخش‌کننده نوبتی کار می‌کنن.
class DeviceArenaMusic implements ArenaMusic {
  static const double volume = 0.4;
  static const Duration arenaLength = Duration(seconds: 32);
  static const Duration battleLength = Duration(milliseconds: 132664);
  static const Duration overlap = Duration(seconds: 4);

  /// مارش محو شدن طولانی نداره، فقط یه لحظه روی هم می‌افته.
  static const Duration battleOverlap = Duration(milliseconds: 250);

  final List<AudioPlayer> _players = [];
  int _current = 0;
  String? _track;
  Duration _length = arenaLength;
  Duration _overlap = overlap;
  bool _playing = false;

  /// چقدر از دور فعلی گذشته (موقع توقف نمی‌شمره).
  final Stopwatch _elapsed = Stopwatch();
  Timer? _next;

  /// بعد از اولین تکرار، پخش‌کننده‌ی دوم هم صدای محوشونده داره.
  bool _looped = false;

  /// کارها به ترتیب انجام می‌شن که دو تا آهنگ قاطی نشه.
  Future<void> _last = Future.value();

  Future<void> _queue(Future<void> Function() job) =>
      // صدا نباید هیچ‌وقت بازی رو خراب کنه.
      _last = _last.then((_) => job()).catchError((Object _) {});

  Future<void> _create() async {
    while (_players.length < 2) {
      final player = AudioPlayer();
      // آهنگی که کاربر خودش گذاشته قطع نشه.
      await player.setAudioContext(
          AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
              .build());
      await player.setReleaseMode(ReleaseMode.stop);
      _players.add(player);
    }
  }

  /// دور تازه رو از اول روی پخش‌کننده‌ی [_current] شروع می‌کنه.
  Future<void> _start() async {
    _elapsed
      ..reset()
      ..start();
    _schedule();
    await _players[_current]
        .play(AssetSource('music/$_track.ogg'), volume: volume);
  }

  void _schedule() {
    _next?.cancel();
    _next = Timer(_length - _overlap - _elapsed.elapsed, () {
      _queue(() async {
        if (!_playing) return;
        _current = 1 - _current;
        _looped = true;
        await _start();
      });
    });
  }

  /// پخش‌کننده‌ی قبلی هنوز داره محو می‌شه؟
  bool get _fading => _looped && _elapsed.elapsed < _overlap;

  @override
  Future<void> play(Arena arena) => _play(arena.name, arenaLength);

  @override
  Future<void> playBattle({bool restart = false}) =>
      _play('battle', battleLength, restart: restart);

  Future<void> _play(String track, Duration length, {bool restart = false}) =>
      _queue(() async {
        await _create();
        if (_track != track || restart) {
          _next?.cancel();
          for (final player in _players) {
            await player.stop();
          }
          _track = track;
          _length = length;
          _overlap = track == 'battle' ? battleOverlap : overlap;
          _playing = true;
          _looped = false;
          await _start();
        } else if (!_playing) {
          _playing = true;
          _elapsed.start();
          _schedule();
          await _players[_current].resume();
          if (_fading) await _players[1 - _current].resume();
        }
      });

  @override
  Future<void> pause() => _queue(() async {
        if (!_playing) return;
        _playing = false;
        _next?.cancel();
        _elapsed.stop();
        for (final player in _players) {
          await player.pause();
        }
      });

  @override
  Future<void> dispose() => _queue(() async {
        _playing = false;
        _next?.cancel();
        for (final player in _players) {
          await player.dispose();
        }
        _players.clear();
      });
}
