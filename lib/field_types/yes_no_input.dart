import 'package:flutter/material.dart';

import 'field_input.dart';

Widget buildYesNoInput(FieldInputArgs args) {
  final value = args.value;
  return InputDecorator(
    decoration: InputDecoration(
      labelText: fieldTitle(args.field),
      errorText: args.errorText,
      border: const OutlineInputBorder(),
    ),
    child: SegmentedButton<String>(
      key: ValueKey('field_${args.field.key}'),
      emptySelectionAllowed: true,
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: '1', label: Text('بله')),
        ButtonSegment(value: '0', label: Text('نه')),
      ],
      selected: value == null ? <String>{} : {value},
      onSelectionChanged: (s) => args.onChanged(s.isEmpty ? null : s.first),
    ),
  );
}
