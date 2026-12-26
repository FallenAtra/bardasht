import 'package:flutter/material.dart';

/// هر چند تا برداشت یه بار جمله مخصوص نشون داده بشه.
const int milestoneEvery = 30;
const String milestoneText = 'داری با برنامه حال می‌کنیا';

const Color _gold = Color(0xFFE6C27A);

/// نشان «ثبت شد»: یه حلقه طلایی آروم میاد و محو می‌شه. جلوی لمس رو نمی‌گیره.
void showSavedMark(OverlayState overlay, {required int total}) {
  final milestone = total > 0 && total % milestoneEvery == 0;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _SavedMark(
      message: milestone ? milestoneText : 'ثبت شد',
      duration: Duration(milliseconds: milestone ? 3200 : 1200),
      onDone: () {
        entry.remove();
        entry.dispose();
      },
    ),
  );
  overlay.insert(entry);
}

class _SavedMark extends StatefulWidget {
  const _SavedMark({
    required this.message,
    required this.duration,
    required this.onDone,
  });

  final String message;
  final Duration duration;
  final VoidCallback onDone;

  @override
  State<_SavedMark> createState() => _SavedMarkState();
}

class _SavedMarkState extends State<_SavedMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duration);

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final ms = _c.value * widget.duration.inMilliseconds;
          final left = widget.duration.inMilliseconds - ms;
          final fadeIn = (ms / 250).clamp(0.0, 1.0);
          final fadeOut = (left / 350).clamp(0.0, 1.0);
          final ring = Curves.easeInOutCubic.transform((ms / 700).clamp(0.0, 1.0));
          return Opacity(
            opacity: fadeIn * fadeOut,
            child: Center(
              child: Transform.scale(
                scale: 0.92 + 0.08 * Curves.easeOutCubic.transform(fadeIn),
                child: Material(
                  color: scheme.surfaceContainerHigh,
                  elevation: 12,
                  shadowColor: _gold,
                  borderRadius: BorderRadius.circular(24),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox.square(
                          dimension: 72,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox.expand(
                                child: CircularProgressIndicator(
                                  value: ring,
                                  strokeWidth: 3,
                                  color: _gold,
                                ),
                              ),
                              Opacity(
                                opacity: ring,
                                child: Icon(Icons.check_rounded,
                                    size: 40, color: scheme.primary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        child!,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
        child: Text(
          widget.message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}

/// نوار باریک پیشرفت فرم؛ کامل که بشه طلایی می‌شه.
class FormProgress extends StatelessWidget implements PreferredSizeWidget {
  const FormProgress({super.key, required this.filled, required this.total});

  final int filled;
  final int total;

  @override
  Size get preferredSize => const Size.fromHeight(22);

  static String _fa(int n) =>
      n.toString().split('').map((d) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(d)]).join();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final target = total == 0 ? 0.0 : filled / total;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: Row(
        children: [
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: target),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 5,
                borderRadius: BorderRadius.circular(3),
                color: filled == total ? _gold : theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${_fa(filled)} از ${_fa(total)}',
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
