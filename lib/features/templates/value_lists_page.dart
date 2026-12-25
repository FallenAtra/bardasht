import 'package:flutter/material.dart';

import '../../core/digits.dart';
import '../../data/template_repository.dart';
import '../../domain/record_validation.dart';
import '../../domain/value_list.dart';

/// دیالوگ ساده با یک یا دو ورودی متنی. خروجی: متن‌ها، یا null اگه بی‌خیال شد.
class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.labels,
    required this.validate,
    this.initial = const [],
    this.lockFirst = false,
  });

  final String title;
  final List<String> labels;
  final List<String> initial;
  final bool lockFirst;

  /// پیام خطا، یا null اگه درسته.
  final String? Function(List<String> values) validate;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final List<TextEditingController> _controllers = [
    for (var i = 0; i < widget.labels.length; i++)
      TextEditingController(
        text: i < widget.initial.length ? widget.initial[i] : '',
      ),
  ];
  String? _error;

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final values = [for (final c in _controllers) c.text.trim()];
    final problem = widget.validate(values);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    Navigator.of(context).pop(values);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < widget.labels.length; i++)
            TextField(
              key: ValueKey('text_$i'),
              controller: _controllers[i],
              enabled: !(widget.lockFirst && i == 0),
              decoration: InputDecoration(labelText: widget.labels[i]),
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
          key: const ValueKey('text_ok'),
          onPressed: _submit,
          child: const Text('ذخیره'),
        ),
      ],
    );
  }
}

/// همه فهرست‌های کد + ساخت فهرست جدید.
class ValueListsPage extends StatefulWidget {
  const ValueListsPage({super.key, required this.repository});

  final TemplateRepository repository;

  @override
  State<ValueListsPage> createState() => _ValueListsPageState();
}

class _ValueListsPageState extends State<ValueListsPage> {
  List<ValueList>? _lists;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lists = await widget.repository.listValueLists();
    if (mounted) setState(() => _lists = lists);
  }

  Future<void> _open(ValueList list) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ValueListPage(repository: widget.repository, list: list),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _newList() async {
    final values = await showDialog<List<String>>(
      context: context,
      builder: (_) => _TextDialog(
        title: 'فهرست جدید',
        labels: const ['اسم فهرست'],
        validate: (v) => v[0].isEmpty ? 'اسم فهرست رو بنویس' : null,
      ),
    );
    if (values == null) return;
    final list = ValueList(
      id: 'list_${DateTime.now().microsecondsSinceEpoch}',
      name: values[0],
      items: const [],
    );
    await widget.repository.saveValueList(list);
    if (mounted) await _open(list);
  }

  @override
  Widget build(BuildContext context) {
    final lists = _lists;
    return Scaffold(
      appBar: AppBar(title: const Text('فهرست کدها')),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('new_list'),
        onPressed: _newList,
        icon: const Icon(Icons.add),
        label: const Text('فهرست جدید'),
      ),
      body: lists == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              children: [
                for (final l in lists)
                  Card(
                    child: ListTile(
                      key: ValueKey('list_${l.id}'),
                      title: Text(l.name),
                      subtitle: Text('${l.items.length} کد'),
                      trailing: const Icon(Icons.chevron_left),
                      onTap: () => _open(l),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// کدهای یه فهرست: اضافه، تغییر اسم و حذف. هر تغییر همون لحظه ذخیره می‌شه.
class ValueListPage extends StatefulWidget {
  const ValueListPage({super.key, required this.repository, required this.list});

  final TemplateRepository repository;
  final ValueList list;

  @override
  State<ValueListPage> createState() => _ValueListPageState();
}

class _ValueListPageState extends State<ValueListPage> {
  late ValueList _list = widget.list;

  Future<void> _save(List<ValueItem> items) async {
    // وقتی خود کاربر دستش بزنه دیگه «حدسی» حساب نمی‌شه.
    final next = ValueList(id: _list.id, name: _list.name, items: items);
    setState(() => _list = next);
    await widget.repository.saveValueList(next);
  }

  Future<void> _edit([ValueItem? old]) async {
    final values = await showDialog<List<String>>(
      context: context,
      builder: (_) => _TextDialog(
        title: old == null ? 'کد جدید' : 'ویرایش اسم',
        labels: const ['کد', 'اسم'],
        initial: old == null ? const [] : [old.code, old.label],
        lockFirst: old != null,
        validate: (v) {
          final code = normalizeDigits(v[0]);
          if (code.isEmpty) return 'کد رو بنویس';
          if (code.contains(multiSeparator)) return 'توی کد از | استفاده نکن';
          if (old == null && _list.labelFor(code) != null) return 'این کد تکراریه';
          if (v[1].isEmpty) return 'اسم رو بنویس';
          return null;
        },
      ),
    );
    if (values == null) return;
    final item = ValueItem(old?.code ?? normalizeDigits(values[0]), values[1]);
    await _save(old == null
        ? [..._list.items, item]
        : [for (final i in _list.items) i.code == old.code ? item : i]);
  }

  Future<void> _delete(ValueItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('کد ${item.code} حذف بشه؟'),
        content: const Text(
          'برداشت‌های قبلی پاک نمی‌شن، ولی اگه ویرایششون کنی باید کد دیگه‌ای انتخاب کنی.',
        ),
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
    if (ok == true) {
      await _save([for (final i in _list.items) if (i.code != item.code) i]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_list.name)),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('new_code'),
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('کد جدید'),
      ),
      body: _list.items.isEmpty
          ? const Center(child: Text('هنوز کدی نداره.'))
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: _list.items.length,
              itemBuilder: (_, i) {
                final item = _list.items[i];
                return ListTile(
                  key: ValueKey('code_${item.code}'),
                  leading: Text(item.code),
                  title: Text(item.label),
                  onTap: () => _edit(item),
                  trailing: IconButton(
                    key: ValueKey('delete_code_${item.code}'),
                    tooltip: 'حذف',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(item),
                  ),
                );
              },
            ),
    );
  }
}
