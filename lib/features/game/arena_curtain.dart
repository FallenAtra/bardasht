import 'package:flutter/material.dart';

import 'arena_scene.dart';
import 'arenas.dart';

/// پرده‌ی رسیدن به آرنای جدید: منظره از بالا میاد پایین، اسمش ظاهر می‌شه و
/// بعد محو می‌شه.
class ArenaCurtain extends StatelessWidget {
  const ArenaCurtain({super.key, required this.arena, required this.progress});

  final Arena arena;
  final Animation<double> progress;

  static const Duration duration = Duration(milliseconds: 2600);

  /// از این لحظه به بعد پرده کل صفحه رو گرفته.
  static const double covered = 0.3;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        final t = progress.value;
        final drop = Curves.easeOutCubic.transform((t / covered).clamp(0, 1));
        final name =
            Curves.easeOutBack.transform(((t - 0.25) / 0.25).clamp(0, 1));
        final fade = 1 - ((t - 0.75) / 0.25).clamp(0.0, 1.0);
        return Opacity(
          opacity: fade,
          child: FractionalTranslation(
            translation: Offset(0, drop - 1),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: ArenaScene(arena)),
                Center(
                  child: Transform.scale(
                    scale: name,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 36, vertical: 20),
                      decoration: BoxDecoration(
                        color:
                            theme.colorScheme.surface.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('آرنای جدید', style: theme.textTheme.titleMedium),
                          Text(arena.label,
                              style: theme.textTheme.displaySmall),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
