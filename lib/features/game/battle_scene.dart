import 'dart:math';

import 'package:flutter/material.dart';

/// پس‌زمینه‌ی مسابقه: آسمون سرخ، قلعه، پرچم‌ها و جرقه‌هایی که بالا می‌رن.
class BattleScene extends CustomPainter {
  BattleScene({this.motion}) : super(repaint: motion);

  final Animation<double>? motion;

  static const Duration loop = Duration(seconds: 12);

  @override
  void paint(Canvas canvas, Size size) {
    final t = motion?.value ?? 0;
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRect(rect);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF12040A), Color(0xFF5A0F12), Color(0xFFD9531E)],
        ).createShader(rect),
    );
    // خورشید سرخ
    canvas.drawCircle(
        Offset(w * 0.5, h * 0.8), w * 0.34, Paint()..color = const Color(0x66FF9A3C));

    final dark = Paint()..color = const Color(0xFF160608);
    // دیوار و برج‌های قلعه
    canvas.drawRect(Rect.fromLTRB(0, h * 0.9, w, h), dark);
    for (var x = 0.0; x < w; x += 22) {
      canvas.drawRect(Rect.fromLTWH(x, h * 0.9 - 9, 12, 9), dark);
    }
    for (final (x, top) in [(0.03, 0.8), (0.42, 0.84), (0.81, 0.78)]) {
      final left = w * x, width = w * 0.16, y = h * top;
      canvas.drawRect(Rect.fromLTRB(left, y, left + width, h), dark);
      for (var i = 0; i < 3; i++) {
        canvas.drawRect(
            Rect.fromLTWH(left + i * width * 0.38, y - 10, width * 0.24, 10), dark);
      }
      // پرچمِ موج‌دار
      final pole = left + width / 2;
      canvas.drawRect(Rect.fromLTWH(pole - 1, y - 52, 2.5, 52), dark);
      final wave = sin(2 * pi * (t * 8 + x)) * 5;
      canvas.drawPath(
        Path()
          ..moveTo(pole, y - 52)
          ..quadraticBezierTo(pole + 18, y - 56 + wave, pole + 36, y - 48 - wave)
          ..lineTo(pole + 30, y - 40)
          ..quadraticBezierTo(pole + 16, y - 36 + wave, pole, y - 34)
          ..close(),
        Paint()..color = const Color(0xFFE53935),
      );
    }
    // جرقه‌ها
    for (var i = 0; i < 40; i++) {
      final rise = ((i * 37 % 97) / 97 + t * (1 + i % 3)) % 1;
      final x = (i * 61 % 100) / 100 * w + sin(2 * pi * (t * 3 + i / 11)) * 10;
      canvas.drawCircle(
        Offset(x, h * (1 - rise)),
        1.2 + i % 3 * 0.7,
        Paint()
          ..color = const Color(0xFFFFB74D).withValues(alpha: (1 - rise) * 0.9),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(BattleScene oldDelegate) => oldDelegate.motion != motion;
}
