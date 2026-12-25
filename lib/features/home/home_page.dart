import 'package:flutter/material.dart';

import '../../data/template_repository.dart';
import '../../domain/form_template.dart';
import '../templates/template_detail_page.dart';

/// صفحه خانه. فعلاً لیست قالب‌ها رو نشون می‌ده؛ پروژه‌ها توی مرحله‌های بعد میان.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.repository});

  final TemplateRepository repository;

  static const String versionLabel = 'نسخه ۰٫۴ - مرحله M3';

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<FormTemplate>> _templates;

  @override
  void initState() {
    super.initState();
    _templates = widget.repository.listTemplates();
  }

  Future<void> _open(FormTemplate template) async {
    final lists = await widget.repository.listValueLists();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TemplateDetailPage(
          template: template,
          valueLists: {for (final l in lists) l.id: l},
          repository: widget.repository,
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      _templates = widget.repository.listTemplates();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('برداشت')),
      body: FutureBuilder<List<FormTemplate>>(
        future: _templates,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('یه مشکلی پیش اومد و قالب‌ها لود نشدن.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final templates = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('خوش اومدی به برداشت', style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'فرم برداشت بساز و توی محل، بدون اینترنت، سریع پرش کن.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              Text('قالب‌های فرم', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (templates.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text('هنوز قالبی نداری.')),
                ),
              for (final t in templates)
                Card(
                  child: ListTile(
                    title: Text(t.name),
                    subtitle: Text('${t.sections.length} بخش · ${t.fieldCount} فیلد'),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => _open(t),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: null,
                icon: const Icon(Icons.add),
                label: const Text('پروژه جدید (به‌زودی)'),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(HomePage.versionLabel, style: theme.textTheme.labelMedium),
              ),
            ],
          );
        },
      ),
    );
  }
}
