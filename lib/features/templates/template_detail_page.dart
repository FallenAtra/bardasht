import 'package:flutter/material.dart';

import '../../domain/field_def.dart';
import '../../domain/form_template.dart';
import '../../domain/value_list.dart';

/// نمایش فقط‌خواندنی یه قالب (ویرایش توی مرحله M3 میاد).
class TemplateDetailPage extends StatelessWidget {
  const TemplateDetailPage({
    super.key,
    required this.template,
    required this.valueLists,
  });

  final FormTemplate template;
  final Map<String, ValueList> valueLists;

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
      appBar: AppBar(title: Text(template.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
