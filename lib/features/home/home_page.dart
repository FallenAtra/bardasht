import 'package:flutter/material.dart';

import '../../backup/backup_file.dart';
import '../../backup/pick_backup.dart';
import '../../data/template_repository.dart';
import '../../domain/form_template.dart';
import '../../domain/project.dart';
import '../../domain/template_editing.dart';
import '../../domain/value_list.dart';
import '../../export/share_export.dart';
import '../game/arena_music.dart';
import '../game/game_page.dart';
import '../game/leaderboard_api.dart';
import '../help/help_page.dart';
import '../projects/project_form_page.dart';
import '../records/records_page.dart';
import '../templates/template_detail_page.dart';
import '../theme/theme_page.dart';
import 'name_dialog.dart';

/// صفحه خانه. فعلاً لیست قالب‌ها رو نشون می‌ده؛ پروژه‌ها توی مرحله‌های بعد میان.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.repository});

  final TemplateRepository repository;

  static const String versionLabel = 'نسخه ۱.۲.۱';
  static const String creditLabel = 'ساخته شده با ♥️ توسط امیرعلی';

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<FormTemplate>> _templates;

  List<Project> _projects = const [];

  Future<void> _loadProjects() async {
    final projects = await widget.repository.listProjects();
    if (mounted) setState(() => _projects = projects);
  }

  @override
  void initState() {
    super.initState();
    _templates = widget.repository.listTemplates();
    _loadProjects();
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
    _loadProjects();
  }

  Future<Map<String, ValueList>> _valueLists() async => {
        for (final l in await widget.repository.listValueLists()) l.id: l,
      };

  Future<void> _openProject(Project project, List<FormTemplate> templates) async {
    final template = templates.where((t) => t.id == project.templateId).firstOrNull;
    if (template == null) return;
    final lists = await _valueLists();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecordsPage(
          repository: widget.repository,
          template: template,
          valueLists: lists,
          project: project,
        ),
      ),
    );
    if (mounted) _reload();
  }

  Future<void> _newProject(List<FormTemplate> templates) async {
    final lists = await _valueLists();
    if (!mounted) return;
    final project = await Navigator.of(context).push(
      MaterialPageRoute<Project>(
        builder: (_) => ProjectFormPage(
          repository: widget.repository,
          templates: templates,
          valueLists: lists,
        ),
      ),
    );
    if (!mounted || project == null) return;
    _reload();
    await _openProject(project, templates);
  }

  void _snack(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> _backup() async {
    try {
      final now = DateTime.now();
      final backup = await packBackup(widget.repository, now);
      String two(int n) => n.toString().padLeft(2, '0');
      final name = 'bardasht_backup_${now.year}${two(now.month)}${two(now.day)}_'
          '${two(now.hour)}${two(now.minute)}.${backup.zipped ? 'zip' : 'json'}';
      if (backup.missing > 0 && mounted) {
        _snack('${backup.missing} عکس پیدا نشد و توی بکاپ نیست.');
      }
      await shareExport([
        ExportFile(
          name,
          backup.bytes,
          backup.zipped ? 'application/zip' : 'application/json',
        ),
      ]);
    } catch (_) {
      if (mounted) _snack('بکاپ گرفته نشد. دوباره امتحان کن.');
    }
  }

  Future<void> _restore() async {
    try {
      final bytes = await pickBackupFile();
      if (bytes == null) return;
      final backup = openBackup(bytes);
      final data = backup.data;
      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('بکاپ برگرده؟'),
          content: Text(
            '${data.records.length} برداشت، ${data.templates.length} قالب و '
            '${backup.photos.length} عکس توشه. '
            'چیزی پاک نمی‌شه، ولی قالب‌ها، فهرست‌ها و پروژه‌هایی که توی گوشی هم هستن '
            'با نسخه بکاپ عوض می‌شن.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('نه'),
            ),
            FilledButton(
              key: const ValueKey('confirm_restore'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('آره، برگردون'),
            ),
          ],
        ),
      );
      if (ok != true) return;
      var added = await restoreBackupFile(widget.repository, backup);
      // بکاپ‌های قدیمی ممکنه برداشت بدون پروژه داشته باشن.
      added -= await widget.repository.deleteLooseRecords();
      if (added < 0) added = 0;
      if (!mounted) return;
      _reload();
      _snack('بازیابی شد. $added برداشت اضافه شد.');
    } on FormatException {
      if (mounted) _snack('این فایل بکاپ برداشت نیست یا خرابه.');
    } catch (_) {
      if (mounted) _snack('بازیابی نشد. دوباره امتحان کن.');
    }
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
    final used = (await widget.repository.listProjects()).any((p) => p.templateId == t.id);
    if (!mounted) return;
    if (count == 0 && used) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('یه پروژه از این قالب استفاده می‌کنه. اول پروژه رو پاک کن.'),
      ));
      return;
    }
    if (count > 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('این قالب توی پروژه‌ها $count برداشت داره. اول اونا رو پاک کن.'),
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
      appBar: AppBar(
        title: const Text('برداشت'),
        actions: [
          IconButton(
            key: const ValueKey('theme_button'),
            tooltip: 'ظاهر برنامه',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ThemePage(repository: widget.repository),
              ),
            ),
          ),
          PopupMenuButton<String>(
            key: const ValueKey('home_menu'),
            onSelected: (a) {
              switch (a) {
                case 'backup':
                  _backup();
                case 'restore':
                  _restore();
                case 'help':
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const HelpPage()),
                  );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'backup', child: Text('گرفتن بکاپ')),
              PopupMenuItem(value: 'restore', child: Text('بازیابی از بکاپ')),
              PopupMenuItem(value: 'help', child: Text('راهنما')),
            ],
          ),
        ],
      ),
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
              Text('پروژه‌ها', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final p in _projects)
                Card(
                  child: ListTile(
                    key: ValueKey('project_${p.id}'),
                    title: Text(p.name),
                    subtitle: Text(templates
                            .where((t) => t.id == p.templateId)
                            .firstOrNull
                            ?.name ??
                        ''),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => _openProject(p, templates),
                  ),
                ),
              FilledButton.icon(
                key: const ValueKey('new_project'),
                onPressed: templates.isEmpty ? null : () => _newProject(templates),
                icon: const Icon(Icons.add),
                label: const Text('پروژه جدید'),
              ),
              const SizedBox(height: 24),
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
              const SizedBox(height: 24),
              Text('حوصلت سر رفته؟', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  key: const ValueKey('game_button'),
                  leading: const Icon(Icons.extension_outlined),
                  title: const Text('کاربری پازلی'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GamePage(
                        repository: widget.repository,
                        music: DeviceArenaMusic(),
                        leaderboard: HttpLeaderboard(),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(HomePage.versionLabel, style: theme.textTheme.labelMedium),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  HomePage.creditLabel,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
