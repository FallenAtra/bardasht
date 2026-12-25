import 'package:flutter/material.dart';

import '../../data/template_repository.dart';
import '../../domain/form_template.dart';
import '../../domain/project.dart';
import '../../domain/record_data.dart';
import '../../domain/value_list.dart';
import '../../field_types/field_input.dart';
import '../../field_types/registry.dart';

/// ساخت یا ویرایش پروژه. خروجی: پروژه ذخیره‌شده.
class ProjectFormPage extends StatefulWidget {
  const ProjectFormPage({
    super.key,
    required this.repository,
    required this.templates,
    required this.valueLists,
    this.project,
  });

  final TemplateRepository repository;
  final List<FormTemplate> templates;
  final Map<String, ValueList> valueLists;

  /// اگه null نباشه یعنی ویرایش؛ قالبش عوض نمی‌شه.
  final Project? project;

  @override
  State<ProjectFormPage> createState() => _ProjectFormPageState();
}

class _ProjectFormPageState extends State<ProjectFormPage> {
  late final _name = TextEditingController(text: widget.project?.name ?? '');
  late String _templateId = widget.project?.templateId ?? widget.templates.first.id;
  late final Map<String, String?> _fixed = {...?widget.project?.fixedValues};
  String? _nameError;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  FormTemplate get _template =>
      widget.templates.firstWhere((t) => t.id == _templateId);

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'اسم پروژه رو بنویس');
      return;
    }
    final keys = {
      for (final f in _template.allFields)
        if (f.fixedPerProject) f.key,
    };
    final project = Project(
      id: widget.project?.id ?? 'prj_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      templateId: _templateId,
      fixedValues: cleanValues({
        for (final e in _fixed.entries)
          if (keys.contains(e.key)) e.key: e.value,
      }),
    );
    await widget.repository.saveProject(project);
    if (mounted) Navigator.of(context).pop(project);
  }

  @override
  Widget build(BuildContext context) {
    final fixedFields = _template.allFields.where((f) => f.fixedPerProject).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.project == null ? 'پروژه جدید' : 'تنظیمات پروژه'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const ValueKey('project_name'),
            controller: _name,
            decoration: InputDecoration(
              labelText: 'اسم پروژه',
              errorText: _nameError,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            key: const ValueKey('project_template'),
            initialValue: _templateId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'قالب فرم',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final t in widget.templates)
                DropdownMenuItem(value: t.id, child: Text(t.name)),
            ],
            onChanged: widget.project != null
                ? null
                : (v) => setState(() {
                      _templateId = v!;
                      _fixed.clear();
                    }),
          ),
          const SizedBox(height: 24),
          if (fixedFields.isNotEmpty) ...[
            Text('مقدارهای ثابت پروژه', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
          ],
          for (final f in fixedFields)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: KeyedSubtree(
                key: ValueKey('$_templateId/${f.key}'),
                child: buildFieldInput(
                  FieldInputArgs(
                    field: f,
                    value: _fixed[f.key],
                    valueList: widget.valueLists[f.valueListId],
                    onChanged: (v) => setState(() => _fixed[f.key] = v),
                  ),
                ),
              ),
            ),
          FilledButton(
            key: const ValueKey('project_save'),
            onPressed: _save,
            child: const Text('ذخیره پروژه'),
          ),
        ],
      ),
    );
  }
}
