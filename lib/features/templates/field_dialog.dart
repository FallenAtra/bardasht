import 'package:flutter/material.dart';

import '../../domain/field_def.dart';
import '../../domain/field_type.dart';
import '../../domain/value_list.dart';

/// ساخت یا ویرایش یه فیلد. موقع ویرایش، کلید و نوع قفلن تا داده‌های قبلی خراب نشن.
class FieldDialog extends StatefulWidget {
  const FieldDialog({
    super.key,
    required this.valueLists,
    required this.takenKeys,
    this.field,
  });

  final Map<String, ValueList> valueLists;

  /// کلیدهای موجود (با حروف کوچیک).
  final Set<String> takenKeys;
  final FieldDef? field;

  @override
  State<FieldDialog> createState() => _FieldDialogState();
}

class _FieldDialogState extends State<FieldDialog> {
  late final _label = TextEditingController(text: widget.field?.label ?? '');
  late final _key = TextEditingController(text: widget.field?.key ?? '');
  late FieldType _type = widget.field?.type ?? FieldType.text;
  late String? _listId = widget.field?.valueListId;
  late bool _required = widget.field?.isRequired ?? false;
  late bool _carry = widget.field?.carryOver ?? false;
  late bool _fixed = widget.field?.fixedPerProject ?? false;
  String? _error;

  bool get _isEdit => widget.field != null;

  @override
  void dispose() {
    _label.dispose();
    _key.dispose();
    super.dispose();
  }

  String? _problem() {
    if (_label.text.trim().isEmpty) return 'اسم فیلد رو بنویس';
    final key = _key.text.trim();
    if (!_isEdit) {
      final keyProblem = validateFieldKey(key);
      if (keyProblem != null) return keyProblem;
      if (widget.takenKeys.contains(key.toLowerCase())) return 'این کلید تکراریه';
    }
    if (_type.usesValueList && _listId == null) return 'فهرست کد رو انتخاب کن';
    return null;
  }

  void _submit() {
    final problem = _problem();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    final old = widget.field;
    Navigator.of(context).pop(FieldDef(
      key: _isEdit ? old!.key : _key.text.trim(),
      label: _label.text.trim(),
      type: _type,
      isRequired: _required,
      carryOver: _carry,
      valueListId: _type.usesValueList ? _listId : null,
      defaultValue: old?.defaultValue,
      fixedPerProject: _fixed,
      unit: old?.unit,
      hint: old?.hint,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(_isEdit ? 'ویرایش فیلد' : 'فیلد جدید'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('dialog_label'),
            controller: _label,
            decoration: const InputDecoration(labelText: 'اسم فیلد'),
          ),
          TextField(
            key: const ValueKey('dialog_key'),
            controller: _key,
            enabled: !_isEdit,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              labelText: 'اسم ستون خروجی',
              helperText: 'انگلیسی، حداکثر ۱۰ حرف',
            ),
          ),
          DropdownButtonFormField<FieldType>(
            key: const ValueKey('dialog_type'),
            initialValue: _type,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'نوع'),
            items: [
              for (final t in FieldType.values)
                DropdownMenuItem(value: t, child: Text(t.label)),
            ],
            onChanged: _isEdit ? null : (t) => setState(() => _type = t!),
          ),
          if (_type.usesValueList)
            DropdownButtonFormField<String>(
              key: const ValueKey('dialog_list'),
              initialValue: widget.valueLists.containsKey(_listId) ? _listId : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'فهرست کد'),
              items: [
                for (final l in widget.valueLists.values)
                  DropdownMenuItem(value: l.id, child: Text(l.name)),
              ],
              onChanged: (v) => setState(() => _listId = v),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('اجباری'),
            value: _required,
            onChanged: (v) => setState(() => _required = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('توی «ذخیره و بعدی» بمونه'),
            value: _carry,
            onChanged: (v) => setState(() => _carry = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('ثابت برای کل پروژه'),
            value: _fixed,
            onChanged: (v) => setState(() => _fixed = v),
          ),
          if (_error != null)
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('بی‌خیال'),
        ),
        FilledButton(
          key: const ValueKey('dialog_ok'),
          onPressed: _submit,
          child: const Text('ذخیره'),
        ),
      ],
    );
  }
}
