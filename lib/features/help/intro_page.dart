import 'package:flutter/material.dart';

/// کلید meta: معرفی بار اول دیده شده.
const String introMetaKey = 'intro_seen';

const List<({IconData icon, String title, String body})> _pages = [
  (
    icon: Icons.post_add,
    title: 'فرم خودت رو داری',
    body: 'یه قالب آماده‌ی کاربری و ساختمان هست. کپیش کن، کم و زیادش کن یا از صفر بساز.',
  ),
  (
    icon: Icons.bolt,
    title: 'توی محل، سریع',
    body: 'پروژه بساز تا حوزه و امثالش یه بار پر بشه، بعد فقط «ذخیره و بعدی» بزن. اینترنت هم نمی‌خواد.',
  ),
  (
    icon: Icons.map_outlined,
    title: 'مستقیم توی ArcMap',
    body: 'خروجی CSV بگیر و بفرست به لپ‌تاپ. مراحلش توی «راهنما»ی منوی سه‌نقطه‌ست.',
  ),
];

class IntroPage extends StatefulWidget {
  const IntroPage({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends State<IntroPage> {
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _pages.length - 1) {
      widget.onDone();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final last = _page == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const ValueKey('intro_skip'),
                onPressed: widget.onDone,
                child: const Text('رد کردن'),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (final p in _pages)
                    Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          children: [
                            Icon(p.icon, size: 96, color: theme.colorScheme.primary),
                            const SizedBox(height: 24),
                            Text(p.title, style: theme.textTheme.headlineSmall),
                            const SizedBox(height: 12),
                            Text(p.body,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.all(3),
                    width: i == _page ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page
                          ? theme.colorScheme.primary
                          : theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('intro_next'),
                  onPressed: _next,
                  child: Text(last ? 'بزن بریم' : 'بعدی'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
