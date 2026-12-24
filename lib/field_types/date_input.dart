import 'package:flutter/material.dart';

import '../core/dates.dart';
import 'field_input.dart';

/// تاریخ: هم شمسی نشون می‌ده هم میلادی. انتخاب‌گر فعلاً میلادیه (شمسی کنارش نوشته می‌شه).
Widget buildDateInput(FieldInputArgs args) => _DateInput(args: args);

class _DateInput extends StatelessWidget {
  const _DateInput({required this.args});

  final FieldInputArgs args;

  Future<void> _pick(BuildContext context) async {
    final current = args.value == null ? null : parseIsoDate(args.value!);
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(1990),
      lastDate: DateTime(2100),
    );
    if (picked != null) args.onChanged(toIsoDate(picked));
  }

  @override
  Widget build(BuildContext context) {
    final f = args.field;
    final date = args.value == null ? null : parseIsoDate(args.value!);
    return InputDecorator(
      decoration: InputDecoration(
        labelText: fieldTitle(f),
        errorText: args.errorText,
        border: const OutlineInputBorder(),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              date == null ? 'انتخاب نشده' : formatDual(date),
              style: date == null ? TextStyle(color: Theme.of(context).hintColor) : null,
            ),
          ),
          TextButton(
            key: ValueKey('date_today_${f.key}'),
            onPressed: () => args.onChanged(toIsoDate(DateTime.now())),
            child: const Text('امروز'),
          ),
          TextButton(
            key: ValueKey('date_pick_${f.key}'),
            onPressed: () => _pick(context),
            child: const Text('انتخاب'),
          ),
          if (args.value != null)
            IconButton(
              tooltip: 'پاک کردن',
              icon: const Icon(Icons.close),
              onPressed: () => args.onChanged(null),
            ),
        ],
      ),
    );
  }
}
