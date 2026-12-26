import 'package:flutter/material.dart';

import '../domain/geo_point.dart';
import '../domain/record_display.dart';
import 'field_input.dart';
import 'location_source.dart';

/// موقعیت GPS: با یه دکمه نقطه‌ای که وایسادی ثبت می‌شه.
Widget buildLocationInput(FieldInputArgs args) => _LocationInput(args: args);

class _LocationInput extends StatefulWidget {
  const _LocationInput({required this.args});

  final FieldInputArgs args;

  @override
  State<_LocationInput> createState() => _LocationInputState();
}

class _LocationInputState extends State<_LocationInput> {
  bool _busy = false;
  String? _problem;

  Future<void> _read() async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    String? problem;
    GeoPoint? point;
    try {
      point = await readLocation();
    } on LocationFailure catch (e) {
      problem = e.message;
    } catch (_) {
      problem = 'موقعیت خونده نشد. دوباره امتحان کن.';
    }
    // اگه وسط کار رفتیم سراغ برداشت بعدی، نتیجه دور ریخته می‌شه.
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = problem;
    });
    if (point != null) widget.args.onChanged(point.encode());
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.args.field;
    final value = widget.args.value;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: fieldTitle(f),
        errorText: _problem ?? widget.args.errorText,
        errorMaxLines: 3,
        border: const OutlineInputBorder(),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _busy
                  ? 'دارم موقعیت رو می‌گیرم...'
                  : (value == null ? 'ثبت نشده' : formatLocation(value)),
            ),
          ),
          if (_busy)
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else ...[
            TextButton(
              key: ValueKey('location_get_${f.key}'),
              onPressed: _read,
              child: Text(value == null ? 'ثبت موقعیت' : 'دوباره'),
            ),
            if (value != null)
              IconButton(
                tooltip: 'پاک کردن',
                icon: const Icon(Icons.close),
                onPressed: () => widget.args.onChanged(null),
              ),
          ],
        ],
      ),
    );
  }
}
