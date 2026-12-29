import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/features/game/arena_scene.dart';
import 'package:bardasht/features/game/arenas.dart';

/// هر منظره رو می‌کشه و توی build/arena_previews ذخیره می‌کنه تا توی CI
/// بشه دیدشون. مربع سفید وسط جای جدول بازیه.
void main() {
  test('منظره‌ی همه‌ی آرناها کشیده می‌شه', () async {
    const size = ui.Size(360, 700);
    Directory('build/arena_previews').createSync(recursive: true);
    for (final arena in Arena.values) {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      ArenaScene(arena).paint(canvas, size);
      // وسط و آخر حرکت هم بدون خطا کشیده بشه.
      for (final t in [0.37, 0.999]) {
        ArenaScene(arena, motion: AlwaysStoppedAnimation(t))
            .paint(ui.Canvas(ui.PictureRecorder()), size);
      }
      canvas.drawRRect(
        ui.RRect.fromLTRBR(14, 160, 346, 492, const ui.Radius.circular(16)),
        ui.Paint()..color = const ui.Color(0xCCFFFFFF),
      );
      final image = await recorder
          .endRecording()
          .toImage(size.width.toInt(), size.height.toInt());
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/arena_previews/${arena.index + 1}_${arena.name}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    }
  });
}
