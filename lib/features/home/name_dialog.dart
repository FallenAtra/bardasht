import 'package:flutter/material.dart';

/// یه اسم از کاربر می‌گیره. خروجی: اسم، یا null اگه بی‌خیال شد.
class NameDialog extends StatefulWidget {
  const NameDialog({super.key, required this.title, this.initial = ''});

  final String title;
  final String initial;

  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const ValueKey('name_field'),
        controller: _name,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'اسم قالب'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('بی‌خیال'),
        ),
        FilledButton(
          key: const ValueKey('name_ok'),
          onPressed: () {
            final name = _name.text.trim();
            if (name.isNotEmpty) Navigator.of(context).pop(name);
          },
          child: const Text('ذخیره'),
        ),
      ],
    );
  }
}
