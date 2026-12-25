import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/digits.dart';
import 'field_input.dart';

/// ورودی متنی مشترک بین متن، کد، عدد صحیح و عدد اعشاری.
class TextualInput extends StatefulWidget {
  const TextualInput({
    super.key,
    required this.args,
    this.keyboardType = TextInputType.text,
    this.formatters = const [],
    this.multiline = false,
  });

  final FieldInputArgs args;
  final TextInputType keyboardType;
  final List<TextInputFormatter> formatters;
  final bool multiline;

  @override
  State<TextualInput> createState() => _TextualInputState();
}

class _TextualInputState extends State<TextualInput> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.args.value ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.args.field;
    return TextField(
      key: ValueKey('field_${f.key}'),
      controller: _controller,
      // فیلد چندخطی با دکمه Enter حتماً کیبورد multiline می‌خواد.
      keyboardType: widget.multiline ? TextInputType.multiline : widget.keyboardType,
      inputFormatters: widget.formatters,
      textInputAction: widget.multiline ? TextInputAction.newline : TextInputAction.next,
      minLines: 1,
      maxLines: widget.multiline ? 4 : 1,
      decoration: InputDecoration(
        labelText: fieldTitle(f),
        hintText: f.hint,
        suffixText: f.unit,
        errorText: widget.args.errorText,
        border: const OutlineInputBorder(),
      ),
      onChanged: widget.args.onChanged,
    );
  }
}

Widget buildTextInput(FieldInputArgs args) =>
    TextualInput(args: args, multiline: true);

/// کد: رقم‌های فارسی خودکار انگلیسی می‌شن (برای وصل شدن درست به ArcGIS).
Widget buildCodeInput(FieldInputArgs args) => TextualInput(
      args: args,
      formatters: const [DigitsNormalizer()],
    );

Widget buildIntegerInput(FieldInputArgs args) => TextualInput(
      args: args,
      keyboardType: TextInputType.number,
      formatters: [const DigitsNormalizer(), FilteringTextInputFormatter.digitsOnly],
    );

Widget buildDecimalInput(FieldInputArgs args) => TextualInput(
      args: args,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      formatters: [
        const DigitsNormalizer(),
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
      ],
    );
