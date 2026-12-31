import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/digits.dart';
import '../../data/template_repository.dart';
import 'achievements_page.dart';
import 'arena_curtain.dart';
import 'arena_music.dart';
import 'arena_scene.dart';
import 'arenas.dart';
import 'arenas_page.dart';
import 'leaderboard_api.dart';
import 'leaderboard_page.dart';
import 'ranked_page.dart';
import 'zoning_game.dart';

/// بدون ساعت؛ امتیاز کل و جدول نیمه‌کاره بعد از هر حرکت ذخیره می‌شه.
class GamePage extends StatefulWidget {
  const GamePage({
    super.key,
    required this.repository,
    this.music,
    this.leaderboard,
    this.animate = true,
  });

  final TemplateRepository repository;

  /// null یعنی بی‌صدا (توی تست‌ها).
  final ArenaMusic? music;

  /// null یعنی بدون لیدربورد (توی تست‌ها).
  final LeaderboardApi? leaderboard;

  /// حرکت منظره؛ توی بیشتر تست‌ها خاموشه چون هیچ‌وقت تموم نمی‌شه.
  final bool animate;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with TickerProviderStateMixin {
  late final AnimationController _motion =
      AnimationController(vsync: this, duration: ArenaScene.loop);
  late final AnimationController _curtain =
      AnimationController(vsync: this, duration: ArenaCurtain.duration);

  /// آرنایی که الان پشت صفحه کشیده می‌شه؛ موقع پرده، دیرتر عوض می‌شه.
  Arena _shown = Arena.village;

  /// آرنایی که توی لیست آرناها داره دیده می‌شه (برای آهنگ).
  Arena? _preview;
  bool _inRanked = false;

  /// تا وضعیت قبلی لود نشده null هست، که چیزی روش نوشته نشه.
  ZoningGame? _loaded;
  ZoningGame get _game => _loaded!;

  int? _gained;
  int _moves = 0;

  static const String _mutedKey = 'game_muted';

  /// دستاوردهایی که بنرشون قبلاً نشون داده شده.
  static const String _seenKey = 'game_seen_achievements';
  static const Duration _bannerTime = Duration(seconds: 3);

  final Set<String> _seen = {};
  final Queue<Achievement> _pending = Queue();
  Achievement? _banner;
  Timer? _bannerTimer;

  /// صدا از اول روشنه.
  bool _muted = false;
  bool _foreground = true;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (state) {
      _foreground = state == AppLifecycleState.resumed;
      _syncMusic();
    });
    _curtain.addListener(() {
      final arena = Arena.of(_game.peak);
      if (_curtain.value >= ArenaCurtain.covered && _shown != arena) {
        setState(() => _shown = arena);
      }
    });
    _curtain.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => _shown = Arena.of(_game.peak));
        _curtain.reset();
        _grantLegacy();
      }
    });
    _load();
  }

  Future<void> _load() async {
    final saved = await widget.repository.getMeta(gameMetaKey);
    final muted = await widget.repository.getMeta(_mutedKey);
    final seen = await widget.repository.getMeta(_seenKey);
    if (!mounted) return;
    setState(() {
      _muted = muted == '1';
      _loaded = ZoningGame.decode(saved);
      _shown = Arena.of(_game.peak);
    });
    _seen.addAll((seen ?? '').split(',').where((n) => n.isNotEmpty));
    // رکوردهای قبل از آپدیت همین‌جا دستاوردشون رو می‌گیرن.
    _announce();
    _syncMusic();
    _grantLegacy();
  }

  /// امتیاز قبل از آپدیت، با یه پیام که کاربر بفهمه از کجا اومده.
  void _grantLegacy() {
    final amount = _game.claimLegacy();
    if (amount == 0) return;
    setState(() {});
    _save();
    _announce();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.card_giftcard, size: 48),
        title: const Text('امتیاز قبلیت برگشت!'),
        content: Text(
          'رسیدی به ${Arena.future.label}. ${faDigits(amount)} امتیازی که قبل از '
          'آپدیت جمع کرده بودی همین الان به امتیازت اضافه شد.',
          textAlign: TextAlign.center,
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('ایول'),
          ),
        ],
      ),
    );
  }

  /// دستاوردهای تازه رو یکی‌یکی توی بنر نشون می‌ده.
  void _announce() {
    final fresh = [
      for (final a in unlockedAchievements(_game))
        if (!_seen.contains(a.name)) a,
    ];
    if (fresh.isEmpty) return;
    _seen.addAll([for (final a in fresh) a.name]);
    widget.repository.setMeta(_seenKey, _seen.join(','));
    _pending.addAll(fresh);
    if (_banner == null) _nextBanner();
  }

  void _nextBanner() {
    setState(() => _banner = _pending.isEmpty ? null : _pending.removeFirst());
    _bannerTimer = _banner == null ? null : Timer(_bannerTime, _nextBanner);
  }

  Future<void> _showArenas() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ArenasPage(
          peak: _game.peak,
          animate: widget.animate,
          onArena: (arena) {
            // آهنگ آرنای قفل لو نمی‌ره؛ آخرین آرنای باز می‌مونه.
            _preview =
                arena.minScore <= _game.peak ? arena : Arena.of(_game.peak);
            _syncMusic();
          },
        ),
      ),
    );
    if (!mounted) return;
    _preview = null;
    _syncMusic();
  }

  void _showAchievements() => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              AchievementsPage(unlocked: unlockedAchievements(_game)),
        ),
      );

  /// اگه کاربر انیمیشن‌های گوشی رو خاموش کرده، منظره ثابت می‌مونه.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final moving = widget.animate && !MediaQuery.disableAnimationsOf(context);
    if (!moving) {
      _motion.stop();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _sendScore();
    _bannerTimer?.cancel();
    _curtain.dispose();
    _motion.dispose();
    _lifecycle.dispose();
    widget.music?.dispose();
    super.dispose();
  }

  void _syncMusic() {
    if (_loaded == null) return;
    if (_muted || !_foreground) {
      widget.music?.pause();
    } else if (_inRanked) {
      widget.music?.playBattle();
    } else {
      widget.music?.play(_preview ?? Arena.of(_game.peak));
    }
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    widget.repository.setMeta(_mutedKey, _muted ? '1' : '0');
    _syncMusic();
  }

  void _save() => widget.repository.setMeta(gameMetaKey, _game.encode());

  void _tap(int i) {
    final before = Arena.of(_game.peak);
    final gained = _game.place(i);
    if (gained == null) return;
    final arena = Arena.of(_game.peak);
    if (arena != before) {
      if (widget.animate && !MediaQuery.disableAnimationsOf(context)) {
        _curtain.forward(from: 0);
      } else {
        _shown = arena;
      }
    }
    setState(() {
      _gained = gained;
      _moves++;
    });
    _save();
    _announce();
    _syncMusic();
    if (!_curtain.isAnimating) _grantLegacy();
  }

  void _newBoard() {
    setState(() {
      _game.newBoard();
      _gained = null;
    });
    _save();
    _sendScore();
  }

  /// فقط اگه عضو لیدربورد باشه. بی‌صدا؛ اگه نشد دفعه‌ی بعد فرستاده می‌شه.
  Future<void> _sendScore() async {
    final api = widget.leaderboard;
    final game = _loaded;
    if (api == null || game == null) return;
    final token = await widget.repository.getMeta(lbTokenKey);
    if (token == null || token.isEmpty) return;
    try {
      await api.submit(token, game.total);
    } on LeaderboardError catch (_) {}
  }

  Future<void> _showLeaderboard() => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LeaderboardPage(
            repository: widget.repository,
            api: widget.leaderboard!,
            score: _game.total,
          ),
        ),
      );

  Future<void> _showRanked() async {
    if (_game.peak < Arena.city.minScore) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('رنک از آرنای ۳ (۲۰۰۰ امتیاز) باز می‌شه.')));
      return;
    }
    _inRanked = true;
    _syncMusic();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RankedPage(
          animate: widget.animate,
          onMatchStart: () {
            if (!_muted) widget.music?.playBattle(restart: true);
          },
          repository: widget.repository,
          api: widget.leaderboard!,
          score: _game.total,
          peak: _game.peak,
          onBonus: (amount) async {
            _game.addBonus(amount);
            _save();
            await _sendScore();
          },
        ),
      ),
    );
    _inRanked = false;
    if (!mounted) return;
    setState(() {});
    _announce();
    _syncMusic();
    _grantLegacy();
  }

  void _showRules() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('امتیاز هر همسایه (بالا، پایین، چپ، راست):'),
                const SizedBox(height: 8),
                for (var a = 0; a < Zone.values.length; a++)
                  for (var b = a; b < Zone.values.length; b++)
                    if (adjacencyScore(Zone.values[a], Zone.values[b]) != 0)
                      Text(
                        '${Zone.values[a].emoji} ${Zone.values[a].label} کنار '
                        '${Zone.values[b].emoji} ${Zone.values[b].label}: '
                        '${_signed(adjacencyScore(Zone.values[a], Zone.values[b]))}',
                      ),
              ],
            ),
          ),
        ),
      );

  static String _signed(int n) =>
      '\u2066${n > 0 ? '+' : ''}${faDigits(n)}\u2069';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('کاربری پازلی'),
        actions: [
          IconButton(
            key: const ValueKey('game_mute'),
            tooltip: _muted ? 'وصل کردن صدا' : 'قطع صدا',
            icon: Icon(_muted ? Icons.volume_off : Icons.volume_up),
            onPressed: _loaded == null ? null : _toggleMute,
          ),
          Builder(
            builder: (context) => IconButton(
              key: const ValueKey('game_menu'),
              tooltip: 'منو',
              icon: const Icon(Icons.menu),
              onPressed: _loaded == null
                  ? null
                  : () => Scaffold.of(context).openEndDrawer(),
            ),
          ),
        ],
      ),
      // کشیدن از لبه خاموشه که با بازی قاطی نشه؛ فقط با دکمه باز می‌شه.
      endDrawerEnableOpenDragGesture: false,
      endDrawer: _menu(),
      body: Stack(
        children: [
          Positioned.fill(child: _body(theme, scheme)),
          // تا پرده تموم نشه لمس به جدول نمی‌رسه.
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _curtain,
              builder: (_, __) => _curtain.isAnimating
                  ? AbsorbPointer(
                      child: ClipRect(
                        child: ArenaCurtain(
                          arena: Arena.of(_game.peak),
                          progress: _curtain,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          Positioned(
            top: 8,
            left: 12,
            right: 12,
            child: IgnorePointer(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _banner == null
                    ? const SizedBox.shrink()
                    : AchievementBanner(_banner!, key: ValueKey(_banner)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget? _menu() => _loaded == null
      ? null
      : Drawer(
        child: SafeArea(
          child: ListView(
            children: [
              const ListTile(title: Text('کاربری پازلی')),
              const Divider(),
              if (widget.leaderboard != null)
                _menuItem(
                    'game_ranked',
                    _game.peak < Arena.city.minScore
                        ? Icons.lock_outline
                        : Icons.sports_kabaddi,
                    'مسابقه‌ی رنک',
                    _showRanked),
              if (widget.leaderboard != null)
                _menuItem('game_leaderboard', Icons.leaderboard_outlined,
                    'لیدربورد', _showLeaderboard),
              _menuItem('game_achievements', Icons.emoji_events_outlined,
                  'دستاوردها', _showAchievements),
              _menuItem(
                  'game_rules', Icons.help_outline, 'قانون‌ها', _showRules),
            ],
          ),
        ),
      );

  Widget _menuItem(
          String key, IconData icon, String title, VoidCallback onTap) =>
      Builder(
        builder: (context) => ListTile(
          key: ValueKey(key),
          leading: Icon(icon),
          title: Text(title),
          onTap: () {
            Navigator.pop(context);
            onTap();
          },
        ),
      );

  Widget _body(ThemeData theme, ColorScheme scheme) {
    return _loaded == null
          ? const Center(child: CircularProgressIndicator())
          // دو تا مرز، که هر فریم فقط منظره دوباره کشیده شه نه جدول.
          : RepaintBoundary(
        child: CustomPaint(
        painter: ArenaScene(_shown, motion: _motion),
        child: RepaintBoundary(
        child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _panel(
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('امتیاز: ${faDigits(_game.total)}',
                        style: theme.textTheme.headlineSmall),
                    Text('رکورد یه جدول: ${faDigits(_game.best)}',
                        style: theme.textTheme.bodyMedium),
                    SizedBox(
                      height: 32,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          _gained == null
                              ? 'روی یه خونه بزن'
                              : _signed(_gained!),
                          key: ValueKey('gain_$_moves'),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: (_gained ?? 0) < 0
                                ? scheme.error
                                : scheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // دکمه‌ی آرنا چسبیده به جدول و هم‌عرضشه.
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final side = max(
                        0.0,
                        min(box.maxWidth,
                            box.maxHeight - _arenaButtonHeight - _arenaGap));
                    return Center(
                      child: SizedBox(
                        width: side,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _arenaButton(theme),
                            const SizedBox(height: _arenaGap),
                            SizedBox.square(
                              dimension: side,
                              child: _panel(
                                GridView.count(
                                  crossAxisCount: ZoningGame.size,
                                  mainAxisSpacing: 6,
                                  crossAxisSpacing: 6,
                                  padding: EdgeInsets.zero,
                                  physics:
                                      const NeverScrollableScrollPhysics(),
                                  children: [
                                    for (var i = 0;
                                        i < _game.cells.length;
                                        i++)
                                      _cell(i),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              _panel(
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_game.isFull) ...[
                      Text(
                        'این جدول: ${_signed(_game.boardScore)}',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        key: const ValueKey('game_new_board'),
                        onPressed: _newBoard,
                        child: const Text('جدول بعدی'),
                      ),
                    ] else
                      Text(
                        'الان: ${_game.next.emoji} ${_game.next.label}'
                        '     بعدی: ${_game.after.emoji}',
                        style: theme.textTheme.titleMedium,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      ),
      ),
      );
  }

  static const double _arenaButtonHeight = 40;
  static const double _arenaGap = 4;

  Widget _arenaButton(ThemeData theme) => SizedBox(
        width: double.infinity,
        height: _arenaButtonHeight,
        child: Material(
          color: theme.colorScheme.surface.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: const ValueKey('game_arenas'),
            borderRadius: BorderRadius.circular(14),
            onTap: _showArenas,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('آرنای ${_shown.label}',
                    style: theme.textTheme.titleSmall),
                const SizedBox(width: 6),
                const Icon(Icons.keyboard_arrow_down),
              ],
            ),
          ),
        ),
      );

  /// پشت نوشته‌ها و جدول، که روی منظره هم خوانا بمونن.
  Widget _panel(Widget child) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(16),
        ),
        child: child,
      );

  Widget _cell(int i) {
    final zone = _game.cells[i];
    return GestureDetector(
      key: ValueKey('cell_$i'),
      onTap: () => _tap(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          // خونه‌ی خالی ته‌رنگ و دور داره که توی تم‌های روشن هم دیده شه.
          color: zone == null
              ? Color.alphaBlend(
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
                  Theme.of(context).colorScheme.surface)
              : Color(zone.color),
          border: zone == null
              ? Border.all(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.55),
                  width: 1.5)
              : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: zone == null
            ? null
            : FittedBox(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(zone.emoji, style: const TextStyle(fontSize: 28)),
                ),
              ),
      ),
    );
  }
}
