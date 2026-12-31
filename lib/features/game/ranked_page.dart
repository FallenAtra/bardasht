import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/digits.dart';
import '../../data/template_repository.dart';
import 'battle_scene.dart';
import 'leaderboard_api.dart';
import 'leaderboard_page.dart';
import 'ranked_match.dart';

/// مسابقه‌ای که نتیجه‌اش هنوز گرفته نشده (برای جایزه بعد از بیرون رفتن).
const String rankedPendingKey = 'ranked_pending';

enum _Phase { loading, noName, lobby, searching, playing, waiting, result }

class RankedPage extends StatefulWidget {
  const RankedPage({
    super.key,
    required this.repository,
    required this.api,
    required this.score,
    required this.peak,
    required this.onBonus,
    this.clock,
    this.onMatchStart,
    this.animate = true,
  });

  final TemplateRepository repository;
  final LeaderboardApi api;
  final int score;
  final int peak;

  /// امتیاز مسابقه که باید به امتیاز کل اضافه شه.
  final Future<void> Function(int amount) onBonus;

  /// ساعت به میلی‌ثانیه؛ فقط تست‌ها عوضش می‌کنن.
  final int Function()? clock;

  /// مسابقه پیدا شد (برای موزیک از اول).
  final VoidCallback? onMatchStart;
  final bool animate;

  @override
  State<RankedPage> createState() => _RankedPageState();
}

class _RankedPageState extends State<RankedPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion =
      AnimationController(vsync: this, duration: BattleScene.loop);

  /// رنگ‌های جنگی، جدا از تم برنامه.
  static final ThemeData _theme = ThemeData(
    useMaterial3: true,
    fontFamily: 'Vazirmatn',
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFFD7381C),
      brightness: Brightness.dark,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      _motion.stop();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  static const Duration _tick = Duration(milliseconds: 200);
  static const int _pollEvery = 1000;

  /// توی رنک این‌قدر دنبال حریف می‌گردیم.
  static const int _searchLimit = 30000;
  bool _casual = false;

  _Phase _phase = _Phase.loading;
  String _token = '';
  RankedInfo? _info;
  RankedMatch? _match;
  final List<List<int>> _moves = [];
  int _score = 0;
  int _startAt = 0;
  int _searchFrom = 0;
  int _lastPoll = 0;
  int? _gained;
  bool _polling = false;
  bool _offline = false;
  String? _error;
  Timer? _timer;

  int _now() =>
      widget.clock?.call() ?? DateTime.now().millisecondsSinceEpoch;

  /// چند میلی‌ثانیه از شروع مسابقه گذشته؛ منفی یعنی شمارش معکوس.
  int get _ms => _now() - _startAt;

  @override
  void initState() {
    super.initState();
    _score = widget.score;
    _open();
    _timer = Timer.periodic(_tick, (_) => _onTick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _motion.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final token = await widget.repository.getMeta(lbTokenKey);
    final pending = await widget.repository.getMeta(rankedPendingKey);
    if (!mounted) return;
    setState(() {
      _token = token ?? '';
      if (_token.isEmpty) {
        _phase = _Phase.noName;
      } else if (pending != null && pending.isNotEmpty) {
        _info = RankedInfo(id: pending, status: 'play');
        _phase = _Phase.waiting;
      } else {
        _phase = _Phase.lobby;
      }
    });
  }

  void _onTick() {
    if (!mounted) return;
    final live = _phase == _Phase.searching ||
        _phase == _Phase.playing ||
        _phase == _Phase.waiting;
    if (!live) return;
    if (_phase == _Phase.playing && _ms >= RankedMatch.duration) {
      _phase = _Phase.waiting;
      _lastPoll = 0;
    }
    if (_phase == _Phase.searching &&
        !_casual &&
        _now() - _searchFrom >= _searchLimit) {
      _cancel();
      setState(() => _error = 'الان حریفی آنلاین نیست. بعداً امتحان کن '
          'یا کژوال بازی کن.');
      return;
    }
    setState(() {});
    if (!_polling && _now() - _lastPoll >= _pollEvery) _poll();
  }

  Future<void> _search({required bool casual}) async {
    setState(() {
      _casual = casual;
      _phase = _Phase.searching;
      _error = null;
      _info = null;
      _match = null;
      _moves.clear();
      _gained = null;
      _searchFrom = _now();
    });
    _polling = true;
    try {
      // سرور امتیاز فعلی رو برای باز بودن رنک لازم داره.
      await widget.api.submit(_token, _score);
      final info =
          await widget.api.findMatch(_token, widget.peak, casual: casual);
      if (!mounted) {
        await widget.api.cancelMatch(_token);
        return;
      }
      await _apply(info);
    } on LeaderboardError catch (e) {
      if (mounted) {
        setState(() {
          _phase = _Phase.lobby;
          _error = e.code == 'offline'
              ? 'وصل نشد. اینترنت رو چک کن.'
              : 'سرور جواب درستی نداد. بعداً امتحان کن.';
        });
      }
    } finally {
      _polling = false;
      _lastPoll = _now();
    }
  }

  Future<void> _poll() async {
    final info = _info;
    if (info == null) return;
    _polling = true;
    _lastPoll = _now();
    final over = _match != null && _ms >= RankedMatch.duration;
    try {
      final fresh = await widget.api.matchState(
        _token,
        info.id,
        moves: _match == null ? null : List.of(_moves),
        finished: over,
      );
      if (mounted) await _apply(fresh);
    } on LeaderboardError catch (e) {
      if (!mounted) return;
      if (e.code == 'no_match') {
        await widget.repository.setMeta(rankedPendingKey, '');
        setState(() => _phase = _Phase.lobby);
      } else {
        setState(() => _offline = true);
      }
    } finally {
      _polling = false;
    }
  }

  Future<void> _apply(RankedInfo info) async {
    _offline = false;
    // کاربر جستجو رو لغو کرده.
    if (_phase == _Phase.lobby) return;
    _info = info;
    if (info.status == 'play' && _phase == _Phase.searching) {
      _match = RankedMatch(info.seed);
      _startAt = _now() + info.startsIn;
      _phase = _Phase.playing;
      widget.onMatchStart?.call();
      await widget.repository.setMeta(rankedPendingKey, info.id);
    } else if (info.status == 'done') {
      _phase = _Phase.result;
      // اول پاک می‌شه که جایزه دو بار داده نشه.
      await widget.repository.setMeta(rankedPendingKey, '');
      _score += info.bonus;
      await widget.onBonus(info.bonus);
    }
    if (mounted) setState(() {});
  }

  void _tap(int cell) {
    final match = _match;
    if (match == null || _phase != _Phase.playing || _ms < 0) return;
    final ms = _ms;
    final gained = match.place(cell, ms);
    if (gained == null) return;
    _moves.add([ms, cell]);
    setState(() => _gained = gained);
  }

  Future<void> _cancel() async {
    setState(() => _phase = _Phase.lobby);
    try {
      await widget.api.cancelMatch(_token);
    } on LeaderboardError catch (_) {}
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('از مسابقه بری بیرون؟'),
        content: const Text('مسابقه با همین امتیازت حساب می‌شه.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('می‌مونم'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('می‌رم'),
          ),
        ],
      ),
    );
    if (leave != true || !mounted) return;
    final info = _info;
    if (info != null) {
      // آخرین حرکت‌ها هم برسه.
      widget.api
          .matchState(_token, info.id, moves: List.of(_moves))
          .then((_) {}, onError: (Object _) {});
    }
    _timer?.cancel();
    setState(() => _phase = _Phase.lobby);
    // تا PopScope دوباره ساخته نشه اجازه‌ی خروج نمی‌ده.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _phase != _Phase.playing && _phase != _Phase.searching,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_phase == _Phase.searching) {
          _cancel();
        } else {
          _confirmLeave();
        }
      },
      child: Theme(
        data: _theme,
        child: Scaffold(
          appBar: AppBar(title: const Text('مسابقه')),
          body: RepaintBoundary(
            child: CustomPaint(
              painter: BattleScene(motion: _motion),
              child: RepaintBoundary(
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _theme.colorScheme.surface
                            .withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Builder(
                        builder: (c) => _content(Theme.of(c)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(ThemeData theme) {
    switch (_phase) {
      case _Phase.loading:
        return const Center(child: CircularProgressIndicator());
      case _Phase.noName:
        return _center([
          const Text('برای مسابقه اول باید یه اسم داشته باشی.'),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LeaderboardPage(
                    repository: widget.repository,
                    api: widget.api,
                    score: _score,
                  ),
                ),
              );
              if (mounted) await _open();
            },
            child: const Text('انتخاب اسم'),
          ),
        ]);
      case _Phase.lobby:
        return _center([
          const Icon(Icons.sports_kabaddi, size: 72),
          const SizedBox(height: 12),
          const Text(
            '۱ دقیقه وقت داری. هر کی امتیاز بیشتری بگیره برنده‌ست.\n'
            'دو امتیاز منفی توی ۳ ثانیه، جدول رو ۳ ثانیه قفل می‌کنه.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          if (_error != null) ...[
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            const SizedBox(height: 8),
          ],
          FilledButton.icon(
            key: const ValueKey('ranked_find'),
            onPressed: () => _search(casual: false),
            icon: const Icon(Icons.military_tech),
            label: const Text('رنک (با آدم واقعی)'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const ValueKey('ranked_casual'),
            onPressed: () => _search(casual: true),
            icon: const Icon(Icons.smart_toy),
            label: const Text('کژوال (با ربات)'),
          ),
        ]);
      case _Phase.searching:
        return _center([
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text('دنبال حریف... ${faDigits((_now() - _searchFrom) ~/ 1000)}'),
          if (_offline) const Text('اتصال قطع شده'),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: _cancel, child: const Text('لغو')),
        ]);
      case _Phase.playing:
        return _board(theme);
      case _Phase.waiting:
        return _center([
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(_offline
              ? 'اتصال قطع شده؛ دوباره امتحان می‌کنم...'
              : 'منتظر نتیجه...'),
        ]);
      case _Phase.result:
        final info = _info!;
        final title = switch (info.outcome) {
          'win' => 'بردی!',
          'loss' => 'باختی',
          _ => 'مساوی',
        };
        final delta = info.delta >= 0
            ? '+${faDigits(info.delta)}'
            : '−${faDigits(-info.delta)}';
        return _center([
          Text(title, style: theme.textTheme.displaySmall),
          const SizedBox(height: 12),
          Text('تو ${faDigits(info.youScore)}  |  '
              '${info.opponent} ${faDigits(info.opponentScore)}'),
          const SizedBox(height: 8),
          if (!info.bot)
            Text('امتیاز رنک: \u2066$delta\u2069',
                style: theme.textTheme.titleLarge),
          Text('${faDigits(info.bonus)} تا به امتیاز کلت اضافه شد'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => _search(casual: info.bot),
            child: const Text('یه دور دیگه'),
          ),
          TextButton(
            onPressed: () => setState(() => _phase = _Phase.lobby),
            child: const Text('عوض کردن حالت'),
          ),
        ]);
    }
  }

  Widget _center(List<Widget> children) => Center(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      );

  Widget _board(ThemeData theme) {
    final match = _match!;
    final info = _info!;
    final ms = _ms;
    if (ms < 0) {
      return _center([
        Text('حریف: ${info.opponent}', style: theme.textTheme.titleLarge),
        const SizedBox(height: 16),
        Text(faDigits(-ms ~/ 1000 + 1), style: theme.textTheme.displayLarge),
      ]);
    }
    final locked = match.isLocked(ms);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('تو: ${faDigits(match.score)}',
                style: theme.textTheme.titleLarge),
            Text('${info.opponent}: ${faDigits(info.opponentScore)}',
                style: theme.textTheme.titleLarge),
          ],
        ),
        const SizedBox(height: 8),
        // هر فریم از روی ساعت حساب می‌شه که نوارها روون خالی شن.
        AnimatedBuilder(
          animation: _motion,
          builder: (context, _) => _bars(theme, match),
        ),
        SizedBox(
          height: 28,
          child: Text(
            locked
                ? 'قفل شدی!'
                : _offline
                    ? 'اتصال قطع شده'
                    : _gained == null
                        ? ''
                        : '\u2066${_gained! > 0 ? '+' : ''}'
                            '${faDigits(_gained!)}\u2069',
            style: theme.textTheme.titleMedium,
          ),
        ),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Opacity(
                opacity: locked ? 0.4 : 1,
                child: GridView.count(
                  crossAxisCount: RankedMatch.size,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (var i = 0; i < match.cells.length; i++)
                      _cell(theme, i),
                  ],
                ),
              ),
            ),
          ),
        ),
        Text(
          'الان: ${match.next.emoji} ${match.next.label}'
          '     بعدی: ${match.after.emoji}',
          style: theme.textTheme.titleMedium,
        ),
      ],
    );
  }

  Widget _bars(ThemeData theme, RankedMatch match) {
    final ms = _ms;
    final left = (RankedMatch.duration - ms).clamp(0, RankedMatch.duration);
    return Column(
      children: [
        LinearProgressIndicator(
          value: left / RankedMatch.duration,
          minHeight: 10,
        ),
        Text('${faDigits((left / 1000).ceil())} ثانیه'),
        const SizedBox(height: 8),
        // نوار قفل: نصفه یعنی یه منفی دیگه قفلت می‌کنه.
        LinearProgressIndicator(
          value: match.isLocked(ms)
              ? (match.lockedUntil - ms) / RankedMatch.lockTime
              : match.strikeLeft(ms) / 2,
          minHeight: 8,
          color: theme.colorScheme.error,
        ),
      ],
    );
  }

  Widget _cell(ThemeData theme, int i) {
    final zone = _match!.cells[i];
    // با لمسِ اولیه حساب می‌شه، که توی مسابقه‌ی سریع جا نمونه.
    return GestureDetector(
      key: ValueKey('ranked_cell_$i'),
      onTapDown: (_) => _tap(i),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: zone == null ? theme.colorScheme.surface : Color(zone.color),
          border: zone == null
              ? Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.55),
                  width: 1.5)
              : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: zone == null
            ? null
            : Text(zone.emoji, style: const TextStyle(fontSize: 28)),
      ),
    );
  }
}
