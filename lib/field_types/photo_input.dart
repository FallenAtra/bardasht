import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'field_input.dart';
import 'photo_store.dart';

/// یه عکس برای برداشت: از دوربین یا گالری.
Widget buildPhotoInput(FieldInputArgs args) => _PhotoInput(args: args);

class _PhotoInput extends StatefulWidget {
  const _PhotoInput({required this.args});

  final FieldInputArgs args;

  @override
  State<_PhotoInput> createState() => _PhotoInputState();
}

class _PhotoInputState extends State<_PhotoInput> {
  Future<Uint8List?>? _bytes;
  bool _busy = false;
  String? _problem;

  void _load() {
    final name = widget.args.value;
    _bytes = name == null ? null : photoStore.read(name);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_PhotoInput old) {
    super.didUpdateWidget(old);
    if (old.args.value != widget.args.value) _load();
  }

  Future<void> _add({required bool camera}) async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    String? name;
    String? problem;
    try {
      name = await photoStore.add(camera: camera);
    } catch (_) {
      problem = 'عکس ذخیره نشد. دوباره امتحان کن.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = problem;
    });
    if (name != null) widget.args.onChanged(name);
  }

  void _show(Uint8List bytes) => showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          child: InteractiveViewer(child: Image.memory(bytes)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final f = widget.args.field;
    final hasPhoto = widget.args.value != null;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: fieldTitle(f),
        errorText: _problem ?? widget.args.errorText,
        border: const OutlineInputBorder(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasPhoto)
            FutureBuilder<Uint8List?>(
              future: _bytes,
              builder: (context, snapshot) {
                final bytes = snapshot.data;
                if (bytes != null) {
                  return GestureDetector(
                    onTap: () => _show(bytes),
                    child: Image.memory(
                      bytes,
                      height: 160,
                      errorBuilder: (_, __, ___) => const Text('عکس باز نمی‌شه.'),
                    ),
                  );
                }
                return snapshot.connectionState == ConnectionState.done
                    ? const Text('فایل عکس پیدا نشد.')
                    : const SizedBox(height: 160);
              },
            ),
          Wrap(
            spacing: 4,
            children: [
              TextButton.icon(
                key: ValueKey('photo_camera_${f.key}'),
                onPressed: _busy ? null : () => _add(camera: true),
                icon: const Icon(Icons.photo_camera),
                label: const Text('دوربین'),
              ),
              TextButton.icon(
                key: ValueKey('photo_gallery_${f.key}'),
                onPressed: _busy ? null : () => _add(camera: false),
                icon: const Icon(Icons.photo_library),
                label: const Text('گالری'),
              ),
              if (hasPhoto)
                TextButton.icon(
                  key: ValueKey('photo_remove_${f.key}'),
                  onPressed: () => widget.args.onChanged(null),
                  icon: const Icon(Icons.close),
                  label: const Text('برداشتن'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
