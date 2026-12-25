import 'package:flutter/material.dart';

import '../../data/template_repository.dart';
import '../../domain/form_template.dart';
import '../../domain/template_editing.dart';
import '../templates/template_detail_page.dart';
import 'name_dialog.dart';

/// صفحه خانه. فعلاً لیست قالب‌ها رو نشون می‌ده؛ پروژه‌ها توی مرحله‌های بعد میان.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.repository});

  final TemplateRepository repository;

  static const String versionLabel = 'نسخه ۰٫۵ - مرحله M3';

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
    if (mounted) _reload();
  }

  void _reload() {
    setState(() {
      _templates = widget.repository.listTemplates();
    });
  }

  String _newId() => 'tpl_${DateTime.now().microsecondsSinceEpoch}';

  Future<String?> _askName(String title, [String initial = '']) =>
      showDialog<String>(
        context: context,
        builder: (_) => NameDialog(title: title, initial: initial),
      );

  Future<void> _create() async {
    final name = await _askName('قالب جدید');
    if (name == null) return;
    final template = FormTemplate(
      id: _newId(),
      name: name,
      sections: const [SectionDef(title: 'مشخصات', fields: [])],
    );
    await widget.repository.saveTemplate(template);
    if (!mounted) return;
    _reload();
    await _open(template);
  }

  Future<void> _duplicate(FormTemplate t) async {
    final name = await _askName('کپی قالب', 'کپی ${t.name}');
    if (name == null) return;
    await widget.repository.saveTemplate(t.duplicate(_newId(), name));
    if (mounted) _reload();
  }

  Future<void> _rename(FormTemplate t) async {
    final name = await _askName('تغییر اسم', t.name);
    if (name == null) return;
    await widget.repository.saveTemplate(t.duplicate(t.id, name));
    if (mounted) _reload();
  }

  Future<void> _delete(FormTemplate t) async {
    final count = await widget.repository.countRecords(t.id);
    if (!mounted) return;
    if (count > 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('این قالب $count برداشت داره. اول اونا رو پاک کن.'),
      ));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('قالب «${t.name}» حذف بشه؟'),
        content: const Text('بعد از حذف برنمی‌گرده.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('نه'),
          ),
          FilledButton(
            key: const ValueKey('confirm_delete'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('آره، حذف کن'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.repository.deleteTemplate(t.id);
    if (mounted) _reload();
  }

  void _onAction(String action, FormTemplate t) {
    switch (action) {
      case 'copy':
        _duplicate(t);
      case 'rename':
        _rename(t);
      case 'delete':
        _delete(t);
    }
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
                    trailing: PopupMenuButton<String>(
                      key: ValueKey('template_menu_${t.id}'),
                      onSelected: (a) => _onAction(a, t),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'copy', child: Text('کپی')),
                        PopupMenuItem(value: 'rename', child: Text('تغییر اسم')),
                        PopupMenuItem(value: 'delete', child: Text('حذف')),
                      ],
                    ),
                    onTap: () => _open(t),
                  ),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const ValueKey('new_template'),
                onPressed: _create,
                icon: const Icon(Icons.post_add),
                label: const Text('قالب جدید'),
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
