import 'package:flutter/material.dart';

/// صفحه خانه (مرحله M0: فقط اسکلت). لیست پروژه‌ها در مرحله‌های بعد اضافه می‌شود.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const String versionLabel = 'نسخه ۰٫۱ - مرحله M0';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('برداشت')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('به برداشت خوش آمدی', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'ساخت فرم برداشت و پر کردن سریع آن در محل، بدون اینترنت.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Text(versionLabel, style: theme.textTheme.labelMedium),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: null,
            icon: const Icon(Icons.add),
            label: const Text('پروژه جدید (به‌زودی)'),
          ),
        ],
      ),
    );
  }
}
