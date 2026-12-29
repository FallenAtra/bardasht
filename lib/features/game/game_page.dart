import 'package:flutter/material.dart';

import '../../data/template_repository.dart';
import 'arena_scene.dart';
import 'arenas.dart';
import 'zoning_game.dart';

/// بدون ساعت؛ امتیاز کل و جدول نیمه‌کاره بعد از هر حرکت ذخیره می‌شه.
class GamePage extends StatefulWidget {
  const GamePage({super.key, required this.repository});

  final TemplateRepository repository;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  /// تا وضعیت قبلی لود نشده null هست، که چیزی روش نوشته نشه.
  ZoningGame? _loaded;
  ZoningGame get _game => _loaded!;

  int? _gained;
  int _moves = 0;

  @override
  void initState() {
    super.initState();
    widget.repository.getMeta(gameMetaKey).then((saved) {
      if (mounted) setState(() => _loaded = ZoningGame.decode(saved));
    });
  }

  void _save() => widget.repository.setMeta(gameMetaKey, _game.encode());

  void _tap(int i) {
    final gained = _game.place(i);
    if (gained == null) return;
    setState(() {
      _gained = gained;
      _moves++;
    });
    _save();
  }

  void _newBoard() {
    setState(() {
      _game.newBoard();
      _gained = null;
    });
    _save();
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
            onPressed: _showRules,
          ),
        ],
      ),
      body: _loaded == null
          ? const Center(child: CircularProgressIndicator())
          : CustomPaint(
        painter: ArenaScene(Arena.of(_game.peak)),
        child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _panel(
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('آرنای ${Arena.of(_game.peak).label}',
                        style: theme.textTheme.labelLarge),
                    Text('امتیاز: ${_game.total}',
                        style: theme.textTheme.headlineSmall),
                    Text('رکورد یه جدول: ${_game.best}',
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
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: _panel(
                      GridView.count(
                      crossAxisCount: ZoningGame.size,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                      padding: EdgeInsets.zero,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        for (var i = 0; i < _game.cells.length; i++) _cell(i),
                      ],
                    ),
                    ),
                  ),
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
    );
  }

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
