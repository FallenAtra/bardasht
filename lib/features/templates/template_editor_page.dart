import 'package:flutter/material.dart';

import '../../data/template_repository.dart';
import '../../domain/field_def.dart';
import '../../domain/form_template.dart';
import '../../domain/template_editing.dart';
import '../../domain/value_list.dart';
import 'field_dialog.dart';
import 'value_lists_page.dart';

/// ویرایش بخش‌ها و فیلدهای قالب. هر تغییر همون لحظه ذخیره می‌شه.
class TemplateEditorPage extends StatefulWidget {
  const TemplateEditorPage({
    super.key,
    required this.repository,
    required this.template,
    required this.valueLists,
  });

  final TemplateRepository repository;
  final FormTemplate template;
  final Map<String, ValueList> valueLists;

  @override
  State<TemplateEditorPage> createState() => _TemplateEditorPageState();
}

class _TemplateEditorPageState extends State<TemplateEditorPage> {
  late FormTemplate _template = widget.template;
  late Map<String, ValueList> _lists = widget.valueLists;

  Future<void> _openLists() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ValueListsPage(repository: widget.repository),
      ),
    );
    final lists = await widget.repository.listValueLists();
    if (mounted) setState(() => _lists = {for (final l in lists) l.id: l});
  }

  Future<void> _apply(FormTemplate next) async {
    setState(() => _template = next);
    await widget.repository.saveTemplate(next);
  }

  Future<FieldDef?> _askField([FieldDef? field]) => showDialog<FieldDef>(
        context: context,
        builder: (_) => FieldDialog(
          valueLists: _lists,
          takenKeys: {for (final f in _template.allFields) f.key.toLowerCase()},
          field: field,
        ),
      );

  Future<void> _addField(int section) async {
    final field = await _askField();
    if (field != null) await _apply(_template.addField(section, field));
  }

  Future<void> _editField(FieldDef old) async {
    final field = await _askField(old);
    if (field != null) await _apply(_template.replaceField(old.key, field));
  }

  Future<bool> _confirm(String title, String body) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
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
    return ok ?? false;
  }

  Future<void> _addSection() async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => const _SectionDialog(),
    );
    if (title != null) await _apply(_template.addSection(title));
  }

  Future<void> _onFieldAction(String action, FieldDef f) async {
    switch (action) {
      case 'edit':
        await _editField(f);
      case 'up':
        await _apply(_template.moveField(f.key, -1));
      case 'down':
        await _apply(_template.moveField(f.key, 1));
      case 'delete':
        if (await _confirm('فیلد «${f.label}» حذف بشه؟',
            'داده‌هایی که قبلاً ثبت شده پاک نمی‌شن.')) {
          await _apply(_template.removeField(f.key));
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('ویرایش فیلدها'),
        actions: [
          IconButton(
            key: const ValueKey('edit_lists'),
            tooltip: 'فهرست کدها',
            icon: const Icon(Icons.list_alt),
            onPressed: _openLists,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (var i = 0; i < _template.sections.length; i++) ...[
            Row(
              children: [
                Expanded(
                  child: Text(_template.sections[i].title,
                      style: theme.textTheme.titleMedium),
                ),
                IconButton(
                  key: ValueKey('delete_section_$i'),
                  tooltip: 'حذف بخش',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    if (await _confirm('این بخش و فیلدهاش حذف بشه؟',
                        'داده‌هایی که قبلاً ثبت شده پاک نمی‌شن.')) {
                      await _apply(_template.removeSection(i));
                    }
                  },
                ),
              ],
            ),
            for (final f in _template.sections[i].fields)
              Card(
                child: ListTile(
                  title: Text(f.label),
                  subtitle: Text('${f.key} · ${f.type.label}'),
                  onTap: () => _editField(f),
                  trailing: PopupMenuButton<String>(
                    key: ValueKey('menu_${f.key}'),
                    onSelected: (a) => _onFieldAction(a, f),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('ویرایش')),
                      PopupMenuItem(value: 'up', child: Text('ببر بالا')),
                      PopupMenuItem(value: 'down', child: Text('ببر پایین')),
                      PopupMenuItem(value: 'delete', child: Text('حذف')),
                    ],
                  ),
                ),
              ),
            TextButton.icon(
              key: ValueKey('add_field_$i'),
              onPressed: () => _addField(i),
              icon: const Icon(Icons.add),
              label: const Text('فیلد جدید'),
            ),
            const SizedBox(height: 12),
          ],
          OutlinedButton.icon(
            key: const ValueKey('add_section'),
            onPressed: _addSection,
            icon: const Icon(Icons.create_new_folder_outlined),
            label: const Text('بخش جدید'),
          ),
        ],
      ),
    );
  }
}

class _SectionDialog extends StatefulWidget {
  const _SectionDialog();

  @override
  State<_SectionDialog> createState() => _SectionDialogState();
}

class _SectionDialogState extends State<_SectionDialog> {
  final _title = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('بخش جدید'),
      content: TextField(
        key: const ValueKey('section_title'),
        controller: _title,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'اسم بخش'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('بی‌خیال'),
        ),
        FilledButton(
          key: const ValueKey('section_ok'),
          onPressed: () {
            final t = _title.text.trim();
            if (t.isNotEmpty) Navigator.of(context).pop(t);
          },
          child: const Text('ذخیره'),
        ),
      ],
    );
  }
}
