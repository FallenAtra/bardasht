import 'package:flutter/material.dart';

import '../../core/digits.dart';
import 'arena_scene.dart';
import 'arenas.dart';

/// گشتن توی همه‌ی آرناها: روستا پایینه و با کشیدن صفحه به پایین می‌ری بالاتر.
class ArenasPage extends StatefulWidget {
  const ArenasPage({
    super.key,
    required this.peak,
    required this.onArena,
    this.animate = true,
  });

  /// بالاترین امتیاز کاربر؛ قفل بودن و نوار پیشرفت از روی اینه.
  final int peak;

  /// هر بار آرنای روی صفحه عوض می‌شه (برای آهنگش).
  final ValueChanged<Arena> onArena;

  final bool animate;

  @override
  State<ArenasPage> createState() => _ArenasPageState();
}

class _ArenasPageState extends State<ArenasPage>
    with SingleTickerProviderStateMixin {
  late final PageController _pages =
      PageController(initialPage: Arena.of(widget.peak).index);
  late final AnimationController _motion =
      AnimationController(vsync: this, duration: ArenaScene.loop);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      _motion.stop();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('آرناها')),
      body: PageView(
        key: const ValueKey('arena_list'),
        controller: _pages,
        scrollDirection: Axis.vertical,
        reverse: true,
        onPageChanged: (i) => widget.onArena(Arena.values[i]),
        children: [for (final a in Arena.values) _page(context, a)],
      ),
    );
  }

  Widget _page(BuildContext context, Arena arena) {
    final theme = Theme.of(context);
    final open = widget.peak >= arena.minScore;
    final progress =
        arena.minScore == 0 ? 1.0 : (widget.peak / arena.minScore).clamp(0.0, 1.0);
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(painter: ArenaScene(arena, motion: _motion)),
        ),
        if (!open) const ColoredBox(color: Color(0x99000000)),
        Align(
          alignment: const Alignment(0, -0.35),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(open ? Icons.lock_open : Icons.lock, size: 36),
                const SizedBox(height: 8),
                Text('آرنای ${faDigits(arena.index + 1)}: ${arena.label}',
                    style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(arena.range),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(5),
                ),
                const SizedBox(height: 6),
                Text(open
                    ? 'باز شده'
                    : '${faDigits(widget.peak)} از ${faDigits(arena.minScore)}'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
