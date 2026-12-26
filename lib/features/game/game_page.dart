import 'package:flutter/material.dart';

import '../../data/template_repository.dart';
import 'zoning_game.dart';

const String gameBestKey = 'game_best';
const Duration gameDuration = Duration(seconds: 30);

/// یه دور ۳۰ ثانیه‌ای. ساعت با اولین حرکت راه میفته.
class GamePage extends StatefulWidget {
  const GamePage({super.key, required this.repository});

  final TemplateRepository repository;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: gameDuration)
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _finish();
        });

  ZoningGame _game = ZoningGame();
  int _best = 0;
  int? _gained;
  int _moves = 0;
  bool _over = false;
  bool _record = false;

  @override
  void initState() {
    super.initState();
    widget.repository.getMeta(gameBestKey).then((v) {
      if (mounted) setState(() => _best = int.tryParse(v ?? '') ?? 0);
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _tap(int i) {
    if (_over) return;
    final gained = _game.place(i);
    if (gained == null) return;
    if (!_clock.isAnimating) _clock.forward();
    setState(() {
      _gained = gained;
      _moves++;
      if (_game.isFull) _game.clearBoard();
    });
  }

  void _finish() {
    final record = _game.score > _best;
    setState(() {
      _over = true;
      _record = record;
      if (record) _best = _game.score;
    });
    if (record) widget.repository.setMeta(gameBestKey, '$_best');
  }

  void _restart() {
    _clock.reset();
    setState(() {
      _game = ZoningGame();
      _gained = null;
      _over = false;
      _record = false;
    });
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

  static String _signed(int n) => '\u2066${n > 0 ? '+' : ''}$n\u2069';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('کاربری پازلی'),
        actions: [
          IconButton(
            key: const ValueKey('game_rules'),
            tooltip: 'قانون‌ها',
            icon: const Icon(Icons.help_outline),
            // وسط دور ساعت واینمیسه، پس قانون‌ها فقط بیرون از بازی باز می‌شن.
            onPressed: () {
              if (!_clock.isAnimating) _showRules();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              AnimatedBuilder(
                animation: _clock,
                builder: (context, _) => LinearProgressIndicator(
                  value: 1 - _clock.value,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('امتیاز: ${_signed(_game.score).replaceAll('+', '')}',
                      style: theme.textTheme.titleLarge),
                  Text('رکورد: $_best', style: theme.textTheme.titleMedium),
                ],
              ),
              SizedBox(
                height: 32,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    _gained == null ? 'روی یه خونه بزن' : _signed(_gained!),
                    key: ValueKey('gain_$_moves'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: (_gained ?? 0) < 0 ? scheme.error : scheme.primary,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: GridView.count(
                      crossAxisCount: ZoningGame.size,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        for (var i = 0; i < _game.cells.length; i++) _cell(i),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_over) ...[
                Text(
                  _record ? 'رکورد زدی!' : 'وقت تموم شد',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                FilledButton(
                  key: const ValueKey('game_restart'),
                  onPressed: _restart,
                  child: const Text('یه دور دیگه'),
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
      ),
    );
  }

  Widget _cell(int i) {
    final zone = _game.cells[i];
    return GestureDetector(
      key: ValueKey('cell_$i'),
      onTap: () => _tap(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: zone == null
              ? Theme.of(context).colorScheme.surfaceContainerHighest
              : Color(zone.color),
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
