import 'package:flutter/material.dart';

import '../core/digits.dart';
import '../domain/record_validation.dart';
import '../domain/value_list.dart';
import 'field_input.dart';

/// تا این تعداد گزینه، چیپ‌ها مستقیم روی فرم میان؛ بیشتر از این، با جستجو انتخاب می‌شه.
const int maxInlineChoices = 7;

const String _clearResult = '';

Widget buildSingleChoiceInput(FieldInputArgs args) {
  final list = args.valueList;
  if (list == null) return _MissingList(args: args);
  if (list.items.length <= maxInlineChoices) return _SingleChips(args: args, list: list);
  return _SingleSheetField(args: args, list: list);
}

Widget buildMultiChoiceInput(FieldInputArgs args) {
  final list = args.valueList;
  if (list == null) return _MissingList(args: args);
  return _MultiChips(args: args, list: list);
}

class _MissingList extends StatelessWidget {
  const _MissingList({required this.args});

  final FieldInputArgs args;

  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: InputDecoration(
          labelText: fieldTitle(args.field),
          errorText: 'فهرست کد این فیلد پیدا نشد',
          border: const OutlineInputBorder(),
        ),
        child: const SizedBox(height: 24),
      );
}

class _ChoiceShell extends StatelessWidget {
  const _ChoiceShell({required this.args, required this.child});

  final FieldInputArgs args;
  final Widget child;

  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: InputDecoration(
          labelText: fieldTitle(args.field),
          errorText: args.errorText,
          border: const OutlineInputBorder(),
        ),
        child: child,
      );
}

class _SingleChips extends StatelessWidget {
  const _SingleChips({required this.args, required this.list});

  final FieldInputArgs args;
  final ValueList list;

  @override
  Widget build(BuildContext context) {
    final f = args.field;
    return _ChoiceShell(
      args: args,
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final item in list.items)
            ChoiceChip(
              key: ValueKey('choice_${f.key}_${item.code}'),
              label: Text('${item.code} · ${item.label}'),
              selected: args.value == item.code,
              onSelected: (selected) => args.onChanged(selected ? item.code : null),
            ),
        ],
      ),
    );
  }
}

class _MultiChips extends StatelessWidget {
  const _MultiChips({required this.args, required this.list});

  final FieldInputArgs args;
  final ValueList list;

  Set<String> get _selected {
    final v = args.value;
    if (v == null || v.isEmpty) return <String>{};
    return v.split(multiSeparator).toSet();
  }

  void _toggle(String code, bool on) {
    final next = _selected;
    if (on) {
      next.add(code);
    } else {
      next.remove(code);
    }
    // ترتیب فهرست حفظ می‌شه تا خروجی همیشه یکسان باشه.
    final ordered =
        list.items.map((i) => i.code).where(next.contains).toList();
    args.onChanged(ordered.isEmpty ? null : ordered.join(multiSeparator));
  }

  @override
  Widget build(BuildContext context) {
    final f = args.field;
    final selected = _selected;
    return _ChoiceShell(
      args: args,
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final item in list.items)
            FilterChip(
              key: ValueKey('choice_${f.key}_${item.code}'),
              label: Text('${item.code} · ${item.label}'),
              selected: selected.contains(item.code),
              onSelected: (on) => _toggle(item.code, on),
            ),
        ],
      ),
    );
  }
}

/// فهرست‌های بلند (مثل کد کاربری): یه فیلد که با کلیک، برگه جستجو باز می‌کنه.
class _SingleSheetField extends StatelessWidget {
  const _SingleSheetField({required this.args, required this.list});

  final FieldInputArgs args;
  final ValueList list;

  Future<void> _pick(BuildContext context) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _PickerSheet(list: list, current: args.value),
    );
    if (result == null) return; // بسته شد
    args.onChanged(result == _clearResult ? null : result);
  }

  @override
  Widget build(BuildContext context) {
    final f = args.field;
    final code = args.value;
    final label = code == null ? null : (list.labelFor(code) ?? code);
    return InkWell(
      key: ValueKey('field_${f.key}'),
      onTap: () => _pick(context),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: fieldTitle(f),
          errorText: args.errorText,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: Text(
          code == null ? 'انتخاب کن' : '$code · $label',
          style: code == null
              ? TextStyle(color: Theme.of(context).hintColor)
              : null,
        ),
      ),
    );
  }
}

class _PickerSheet extends StatefulWidget {
  const _PickerSheet({required this.list, required this.current});

  final ValueList list;
  final String? current;

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = normalizeDigits(_query.trim());
    final items = widget.list.items
        .where((i) => q.isEmpty || i.code.contains(q) || i.label.contains(q))
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                key: const ValueKey('picker_search'),
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'کد یا اسم رو بنویس (${widget.list.name})',
                  prefixIcon: const Icon(Icons.search),
                  border: const OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            if (widget.current != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(_clearResult),
                  child: const Text('پاک کردن انتخاب'),
                ),
              ),
            Expanded(
              child: items.isEmpty
                  ? const Center(child: Text('چیزی پیدا نشد.'))
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final item = items[i];
                        return ListTile(
                          key: ValueKey('pick_${item.code}'),
                          leading: Text(item.code),
                          title: Text(item.label),
                          selected: item.code == widget.current,
                          onTap: () => Navigator.of(context).pop(item.code),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
