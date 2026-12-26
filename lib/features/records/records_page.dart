import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../data/template_repository.dart';
import '../../domain/form_template.dart';
import '../../domain/project.dart';
import '../../domain/record_data.dart';
import '../../domain/record_display.dart';
import '../../domain/value_list.dart';
import '../../export/photo_bundle.dart';
import '../../export/share_export.dart';
import '../entry/entry_page.dart';
import '../projects/project_form_page.dart';

/// لیست برداشت‌های ثبت‌شده برای یک قالب؛ با ویرایش و حذف.
class RecordsPage extends StatefulWidget {
  const RecordsPage({
    super.key,
    required this.repository,
    required this.template,
    required this.valueLists,
    this.project,
  });

  /// اگه داده بشه، صفحه همون پروژه‌ست.
  final Project? project;

  final TemplateRepository repository;
  final FormTemplate template;
  final Map<String, ValueList> valueLists;

  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  late Future<List<RecordData>> _records;
  late Project? _project = widget.project;

  Future<List<RecordData>> _load() =>
      widget.repository.listRecords(widget.template.id, projectId: _project?.id);

  Future<void> _editProject() async {
    final saved = await Navigator.of(context).push(
      MaterialPageRoute<Project>(
        builder: (_) => ProjectFormPage(
          repository: widget.repository,
          templates: [widget.template],
          valueLists: widget.valueLists,
          project: _project,
        ),
      ),
    );
    if (mounted && saved != null) setState(() => _project = saved);
  }

  Future<void> _deleteProject() async {
    final records = await _load();
    if (!mounted) return;
    if (records.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('این پروژه برداشت داره. اول اونا رو پاک کن.'),
      ));
      return;
    }
    await widget.repository.deleteProject(_project!.id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _export() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final records = await _load();
      if (records.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('هنوز برداشتی برای خروجی نداری.')),
        );
        return;
      }
      final bundle = await bundlePhotos(
        widget.template,
        records,
        buildExportFiles(widget.template, records, DateTime.now()),
      );
      if (bundle.missing > 0) {
        messenger.showSnackBar(
          SnackBar(content: Text('${bundle.missing} عکس پیدا نشد و توی خروجی نیست.')),
        );
      }
      await shareExport(bundle.files);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('خروجی گرفته نشد. دوباره امتحان کن.')),
      );
    }
  }

  String _fixedSummary(Project p) => [
        for (final f in widget.template.allFields)
          if (p.fixedValues[f.key] != null)
            '${f.label}: ${displayValue(f, p.fixedValues[f.key]!, widget.valueLists)}',
      ].join(' · ');

  @override
  void initState() {
    super.initState();
    _records = _load();
  }

  void _reload() {
    setState(() {
      _records = _load();
    });
  }

  Future<void> _openEntry([RecordData? record]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => EntryPage(
          repository: widget.repository,
          template: widget.template,
          valueLists: widget.valueLists,
          record: record,
          project: _project,
        ),
      ),
    );
    if (mounted) _reload();
  }

  Future<void> _delete(RecordData record) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('این برداشت پاک بشه؟'),
        content: const Text('بعد از پاک شدن برنمی‌گرده.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('نه'),
          ),
          FilledButton(
            key: const ValueKey('confirm_delete'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('آره، پاک کن'),
          ),
        ],
      ),
    );
    if (ok != true || record.id == null) return;
    await widget.repository.deleteRecord(record.id!);
    if (mounted) _reload();
  }

  String _title(RecordData r) {
    final parts = <String>[];
    for (final f in widget.template.allFields.take(4)) {
      final v = r.values[f.key];
      if (v != null) parts.add('${f.label} ${displayValue(f, v, widget.valueLists)}');
    }
    return parts.isEmpty ? 'برداشت ${r.id}' : parts.join(' · ');
  }

  String _subtitle(RecordData r) {
    final parts = <String>[];
    for (final f in widget.template.allFields.skip(4)) {
      final v = r.values[f.key];
      if (v == null) continue;
      parts.add('${f.label}: ${displayValue(f, v, widget.valueLists)}');
      if (parts.length == 3) break;
    }
    final summary = parts.isEmpty ? '' : '${parts.join(' · ')}\n';
    return '$summary${formatDual(r.updatedAt)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_project?.name ?? 'برداشت‌ها: ${widget.template.name}'),
        actions: [
          IconButton(
            key: const ValueKey('export_records'),
            tooltip: 'خروجی CSV',
            icon: const Icon(Icons.share),
            onPressed: _export,
          ),
          if (_project != null) ...[
            IconButton(
              key: const ValueKey('edit_project'),
              tooltip: 'تنظیمات پروژه',
              icon: const Icon(Icons.tune),
              onPressed: _editProject,
            ),
            IconButton(
              key: const ValueKey('delete_project'),
              tooltip: 'حذف پروژه',
              icon: const Icon(Icons.delete_outline),
              onPressed: _deleteProject,
            ),
          ],
        ],
      ),
      bottomNavigationBar: _project == null || _fixedSummary(_project!).isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(_fixedSummary(_project!), textAlign: TextAlign.center),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('fab_new_record'),
        onPressed: () => _openEntry(),
        icon: const Icon(Icons.add),
        label: const Text('برداشت جدید'),
      ),
      body: FutureBuilder<List<RecordData>>(
        future: _records,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('یه مشکلی پیش اومد و برداشت‌ها لود نشدن.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final records = snapshot.data!;
          if (records.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'هنوز برداشتی ثبت نکردی. با دکمه پایین شروع کن.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            itemCount: records.length,
            itemBuilder: (context, i) {
              final r = records[i];
              return Card(
                child: ListTile(
                  key: ValueKey('record_${r.id}'),
                  title: Text(_title(r)),
                  subtitle: Text(_subtitle(r), maxLines: 3, overflow: TextOverflow.ellipsis),
                  isThreeLine: true,
                  onTap: () => _openEntry(r),
                  trailing: IconButton(
                    key: ValueKey('delete_${r.id}'),
                    tooltip: 'پاک کردن',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(r),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
