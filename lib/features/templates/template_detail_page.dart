import 'package:flutter/material.dart';

import '../../data/template_repository.dart';
import '../../domain/field_def.dart';
import '../../domain/form_template.dart';
import '../../domain/value_list.dart';
import '../entry/entry_page.dart';
import '../records/records_page.dart';
import 'template_editor_page.dart';

/// جزئیات یه قالب (ویرایشش توی مرحله M3 میاد) + شروع برداشت و لیست برداشت‌ها.
class TemplateDetailPage extends StatefulWidget {
  const TemplateDetailPage({
    super.key,
    required this.template,
    required this.valueLists,
    required this.repository,
  });

  final FormTemplate template;
  final Map<String, ValueList> valueLists;
  final TemplateRepository repository;

  @override
  State<TemplateDetailPage> createState() => _TemplateDetailPageState();
}

class _TemplateDetailPageState extends State<TemplateDetailPage> {
  late Future<int> _count;

  late FormTemplate template = widget.template;
  late Map<String, ValueList> valueLists = widget.valueLists;

  @override
  void initState() {
    super.initState();
    _count = widget.repository.countRecords(template.id);
  }

  void _refreshCount() {
    setState(() {
      _count = widget.repository.countRecords(template.id);
    });
  }

  Future<void> _newRecord() async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => EntryPage(
          repository: widget.repository,
          template: template,
          valueLists: valueLists,
        ),
      ),
    );
    if (mounted) _refreshCount();
  }

  Future<void> _openRecords() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecordsPage(
          repository: widget.repository,
          template: template,
          valueLists: valueLists,
        ),
      ),
    );
    if (mounted) _refreshCount();
  }

  Future<void> _edit() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TemplateEditorPage(
          repository: widget.repository,
          template: template,
          valueLists: valueLists,
        ),
      ),
    );
    final fresh = await widget.repository.getTemplate(template.id);
    final lists = await widget.repository.listValueLists();
    if (mounted && fresh != null) {
      setState(() {
        template = fresh;
        valueLists = {for (final l in lists) l.id: l};
      });
    }
  }

  String _fieldInfo(FieldDef f) {
    final parts = <String>[f.key, f.type.label];
    if (f.unit != null) parts.add(f.unit!);
    if (f.isRequired) parts.add('اجباریه');
    if (f.fixedPerProject) parts.add('ثابت برای کل پروژه');
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final usedListIds = <String>{
      for (final f in template.allFields)
        if (f.valueListId != null) f.valueListId!,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(template.name),
        actions: [
          IconButton(
            key: const ValueKey('edit_template'),
            tooltip: 'ویرایش فیلدها',
            icon: const Icon(Icons.edit_outlined),
            onPressed: _edit,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('new_record'),
                  // قالب بدون فیلد چیزی برای ثبت نداره.
                  onPressed: template.fieldCount == 0 ? null : _newRecord,
                  icon: const Icon(Icons.add),
                  label: const Text('برداشت جدید'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FutureBuilder<int>(
                  future: _count,
                  builder: (context, snapshot) => OutlinedButton(
                    key: const ValueKey('open_records'),
                    onPressed: _openRecords,
                    child: Text('برداشت‌ها (${snapshot.data ?? 0})'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (template.description != null) ...[
            Text(template.description!, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
          ],
          for (final section in template.sections) ...[
            Text(section.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Card(
              child: Column(
                children: [
                  for (final f in section.fields)
                    ListTile(
                      title: Text(f.label),
                      subtitle: Text(_fieldInfo(f)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (usedListIds.isNotEmpty) ...[
            Text('فهرست کدها', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            for (final id in usedListIds)
              if (valueLists[id] != null) _ValueListTile(list: valueLists[id]!),
          ],
        ],
      ),
    );
  }
}

class _ValueListTile extends StatelessWidget {
  const _ValueListTile({required this.list});

  final ValueList list;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        title: Text(list.name),
        subtitle: list.provisional
            ? const Text('این کدها حدسیه، بعداً خودت درستشون کن')
            : null,
        children: [
          for (final item in list.items)
            ListTile(
              dense: true,
              leading: Text(item.code),
              title: Text(item.label),
            ),
        ],
      ),
    );
  }
}
