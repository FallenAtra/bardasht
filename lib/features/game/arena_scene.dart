/// منظره‌ی هر آرنا، همه با کد (بدون فایل عکس).
library;

import 'dart:math';

import 'package:flutter/material.dart';

import 'arenas.dart';

class ArenaScene extends CustomPainter {
  ArenaScene(this.arena, {this.motion}) : super(repaint: motion);

  final Arena arena;

  /// از ۰ تا ۱ در هر [loop]؛ null یعنی منظره‌ی ثابت.
  final Animation<double>? motion;

  static const Duration loop = Duration(seconds: 24);

  /// همه‌ی حرکت‌ها تعداد دور کامل دارن، که آخر لوپ پرش دیده نشه.
  double get _t => motion?.value ?? 0;

  /// جای افقی چیزی که از یه طرف صفحه می‌ره بیرون و از اون طرف برمی‌گرده.
  double _drift(double x, double width, int laps) {
    const margin = 60.0;
    final span = width + margin * 2;
    return (x + margin + _t * laps * span) % span - margin;
  }

  static const Map<Arena, List<Color>> _sky = {
    Arena.village: [Color(0xFF8FD0F5), Color(0xFFE8F6DD)],
    Arena.town: [Color(0xFFF7B57A), Color(0xFFFCEBCB)],
    Arena.city: [Color(0xFF5B9BD5), Color(0xFFCFE6F7)],
    Arena.metropolis: [Color(0xFF0B1030), Color(0xFF39305F)],
    Arena.future: [Color(0xFF17063B), Color(0xFF7A2A8C)],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _sky[arena]!,
        ).createShader(rect),
    );
    canvas.save();
    canvas.clipRect(rect);
    switch (arena) {
      case Arena.village:
        _village(canvas, size);
      case Arena.town:
        _town(canvas, size);
      case Arena.city:
        _city(canvas, size);
      case Arena.metropolis:
        _metropolis(canvas, size);
      case Arena.future:
        _future(canvas, size);
    }
    canvas.restore();
  }

  static Paint _fill(int color) => Paint()..color = Color(color);

  static void _rect(
          Canvas c, double x, double y, double w, double h, int color) =>
      c.drawRect(Rect.fromLTWH(x, y, w, h), _fill(color));

  static void _triangle(
          Canvas c, Offset a, Offset b, Offset d, int color) =>
      c.drawPath(Path()..addPolygon([a, b, d], true), _fill(color));

  /// تپه‌ای که قله‌اش حدود [top] هست و تا پایین صفحه پر می‌شه.
  static void _hill(Canvas c, Size s, double left, double top, int color) {
    c.drawPath(
      Path()
        ..moveTo(0, s.height)
        ..lineTo(0, left)
        ..quadraticBezierTo(s.width * 0.3, top, s.width * 0.6, left)
        ..quadraticBezierTo(s.width * 0.85, left + 30, s.width, top + 20)
        ..lineTo(s.width, s.height)
        ..close(),
      _fill(color),
    );
  }

  static void _cloud(Canvas c, double x, double y, double r) {
    final paint = _fill(0xE6FFFFFF);
    c.drawCircle(Offset(x, y), r, paint);
    c.drawCircle(Offset(x + r, y - r * 0.5), r * 1.2, paint);
    c.drawCircle(Offset(x + r * 2.1, y), r * 0.9, paint);
    c.drawRect(Rect.fromLTRB(x, y, x + r * 2.1, y + r * 0.9), paint);
  }

  static void _tree(Canvas c, double x, double ground, double r, int leaves) {
    _rect(c, x - r * 0.15, ground - r * 1.4, r * 0.3, r * 1.4, 0xFF7A5234);
    c.drawCircle(Offset(x, ground - r * 1.9), r, _fill(leaves));
  }

  static void _house(Canvas c, double x, double ground, double w, int wall,
      int roof) {
    final h = w * 0.7;
    _rect(c, x, ground - h, w, h, wall);
    _triangle(c, Offset(x - w * 0.12, ground - h), Offset(x + w / 2, ground - h - w * 0.45),
        Offset(x + w * 1.12, ground - h), roof);
    _rect(c, x + w * 0.4, ground - h * 0.5, w * 0.22, h * 0.5, 0xFF6B4226);
    _rect(c, x + w * 0.1, ground - h * 0.75, w * 0.2, w * 0.18, 0xFFFFF3B0);
  }

  /// ساختمون با پنجره‌های منظم؛ [lit] یعنی شب و بعضی پنجره‌ها خاموشن.
  static void _building(Canvas c, double x, double ground, double w, double h,
      int wall, int window, {bool lit = false, int phase = 0}) {
    _rect(c, x, ground - h, w, h, wall);
    final columns = max(2, w ~/ 14);
    final step = w / columns;
    var i = 0;
    for (var y = ground - h + 8; y < ground - 14; y += 16) {
      for (var col = 0; col < columns; col++) {
        i++;
        // چند تا پنجره با گذشت زمان روشن و خاموش می‌شن.
        final shift = i % 9 == 0 ? phase : 0;
        if (lit && (i * 7 + x.toInt() + shift) % 5 < 2) continue;
        _rect(c, x + col * step + step * 0.25, y, step * 0.5, 8, window);
      }
    }
  }

  void _village(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawCircle(Offset(w * 0.82, h * 0.09), 26, _fill(0xFFFFD54F));
    _cloud(c, _drift(w * 0.12, w, 1), h * 0.11, 14);
    _cloud(c, _drift(w * 0.52, w, 1), h * 0.19, 10);
    final bird = Paint()
      ..color = const Color(0xFF45535C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final flap = sin(_t * 2 * pi * 36) * 3;
    for (final p in [Offset(w * 0.42, h * 0.07), Offset(w * 0.5, h * 0.1)]) {
      final x = _drift(p.dx, w, 2);
      c.drawPath(
        Path()
          ..moveTo(x - 8, p.dy + flap)
          ..quadraticBezierTo(x - 4, p.dy - 6, x, p.dy)
          ..quadraticBezierTo(x + 4, p.dy - 6, x + 8, p.dy + flap),
        bird,
      );
    }
    _hill(c, s, h * 0.76, h * 0.64, 0xFF9CCC65);
    _hill(c, s, h * 0.86, h * 0.8, 0xFF7CB342);
    _house(c, w * 0.08, h * 0.91, w * 0.14, 0xFFF5E1C0, 0xFFC0533A);
    _house(c, w * 0.66, h * 0.9, w * 0.12, 0xFFEBD3AE, 0xFFA8442F);
    _house(c, w * 0.42, h * 0.96, w * 0.16, 0xFFF8EBD3, 0xFFB64A35);
    _tree(c, w * 0.3, h * 0.92, w * 0.05, 0xFF388E3C);
    _tree(c, w * 0.87, h * 0.95, w * 0.065, 0xFF2E7D32);
  }

  void _town(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawCircle(Offset(w * 0.2, h * 0.12), 30, _fill(0xFFFFE08A));
    _cloud(c, _drift(w * 0.6, w, 1), h * 0.1, 13);
    _hill(c, s, h * 0.78, h * 0.7, 0xFFC9A45C);
    const walls = [0xFFF4D9B0, 0xFFD9E4D0, 0xFFF2C4B3, 0xFFD6DCEB];
    const roofs = [0xFF9C4A32, 0xFF5E6B4E, 0xFF8E3B46, 0xFF4F5D7A];
    for (var i = 0; i < 4; i++) {
      _house(c, w * (0.04 + i * 0.25), h * 0.86, w * 0.16, walls[i], roofs[i]);
    }
    _rect(c, 0, h * 0.86, w, h * 0.14, 0xFFA68A64);
    _rect(c, 0, h * 0.9, w, h * 0.06, 0xFF6E6A66);
    const leaves = [0xFFE67E22, 0xFFD35400, 0xFFF1A33C];
    for (var i = 0; i < 5; i++) {
      _tree(c, w * (0.01 + i * 0.245), h * 0.89, w * 0.04, leaves[i % 3]);
    }
    // برگ‌های ریخته و در حال ریختن.
    for (var i = 0; i < 18; i++) {
      final fall = ((i * 37 % 95) / 95 + _t * (2 + i % 2)) % 1;
      final sway = sin(2 * pi * (_t * (5 + i % 3) + i / 18)) * 14;
      c.drawOval(
        Rect.fromLTWH(
            (i * 67 % 100) / 100 * w + sway, h * fall * 1.02 - 6, 8, 5),
        _fill(leaves[i % 3]),
      );
    }
  }

  void _city(Canvas c, Size s) {
    final w = s.width, h = s.height;
    _cloud(c, _drift(w * 0.15, w, 1), h * 0.09, 15);
    _cloud(c, _drift(w * 0.65, w, 1), h * 0.15, 12);
    for (var i = 0; i < 8; i++) {
      _rect(c, w * i / 8, h * (0.72 + (i * 3 % 4) * 0.025), w / 8 + 1, h * 0.2,
          0xFF9DBBD3);
    }
    const walls = [0xFF5D7A96, 0xFF8C6D62, 0xFF4F6D7A, 0xFF76668A, 0xFF64808E];
    for (var i = 0; i < 5; i++) {
      _building(c, w * (0.01 + i * 0.2), h * 0.9, w * 0.17,
          h * (0.13 + (i * 2 % 5) * 0.022), walls[i], 0xFFE3F2FD);
    }
    _rect(c, 0, h * 0.9, w, h * 0.1, 0xFF4A4A4F);
    for (var x = 8.0; x < w; x += 36) {
      _rect(c, x, h * 0.95, 18, 3, 0xFFFFFFFF);
    }
    void car(double x, double y, int color) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, 36, 11), const Radius.circular(4)), _fill(color));
      _rect(c, x + 9, y - 7, 18, 8, color);
      c.drawCircle(Offset(x + 8, y + 11), 4, _fill(0xFF111111));
      c.drawCircle(Offset(x + 28, y + 11), 4, _fill(0xFF111111));
    }

    car(_drift(w * 0.12, w, 3), h * 0.918, 0xFFE5534B);
    // این یکی برعکس می‌ره.
    car(_drift(w * 0.62, w, -2), h * 0.963, 0xFFF2C94C);
  }

  void _metropolis(Canvas c, Size s) {
    final w = s.width, h = s.height;
    for (var i = 0; i < 40; i++) {
      final twinkle = 0.5 + 0.5 * sin(2 * pi * (_t * (6 + i % 5) + i / 7));
      c.drawCircle(
        Offset((i * 61 % 100) / 100 * w, (i * 29 % 60) / 100 * h),
        i % 7 == 0 ? 1.8 : 1,
        Paint()..color = Colors.white.withValues(alpha: 0.25 + 0.6 * twinkle),
      );
    }
    c.drawCircle(Offset(w * 0.8, h * 0.1), 22, _fill(0xFFF4F1D0));
    c.drawCircle(Offset(w * 0.8 - 9, h * 0.1 - 6), 19, _fill(0xFF151A3C));
    for (var i = 0; i < 7; i++) {
      _building(c, w * i / 7, h * 0.95, w / 7 - 3,
          h * (0.17 + (i * 5 % 7) * 0.018), 0xFF1F2247, 0x66FFE9A0,
          lit: true, phase: (_t * 8).floor());
    }
    for (var i = 0; i < 5; i++) {
      final x = w * (0.04 + i * 0.21);
      final height = h * (0.11 + (i * 3 % 5) * 0.03);
      _building(c, x, h * 0.96, w * 0.14, height, 0xFF0E1029, 0xFFFFD866,
          lit: true, phase: (_t * 12).floor());
      _rect(c, x + w * 0.069, h * 0.96 - height - 18, 2, 18, 0xFF0E1029);
      if (((_t * 24).floor() + i).isEven) {
        c.drawCircle(Offset(x + w * 0.069 + 1, h * 0.96 - height - 19), 3,
            _fill(0xFFFF5252));
      }
    }
    _rect(c, 0, h * 0.96, w, h * 0.04, 0xFF07081A);
  }

  void _future(Canvas c, Size s) {
    final w = s.width, h = s.height;
    for (var i = 0; i < 25; i++) {
      final twinkle = 0.5 + 0.5 * sin(2 * pi * (_t * (5 + i % 4) + i / 5));
      c.drawCircle(
        Offset((i * 43 % 100) / 100 * w, (i * 17 % 55) / 100 * h),
        1,
        Paint()..color = Colors.white.withValues(alpha: 0.2 + 0.6 * twinkle),
      );
    }
    final planet = Offset(w * 0.2, h * 0.11);
    c.drawCircle(planet, 24, _fill(0xFFFF8AC6));
    c.drawOval(
      Rect.fromCenter(center: planet, width: 78, height: 16),
      Paint()
        ..color = const Color(0xFF7FF6FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    const neon = [0xFF38E8FF, 0xFFFF4FD8, 0xFF8CFF66];
    for (var i = 0; i < 6; i++) {
      final x = w * (0.03 + i * 0.163);
      final top = h * 0.96 - h * (0.14 + (i * 5 % 6) * 0.028);
      final tower = RRect.fromRectAndCorners(
        Rect.fromLTRB(x, top, x + w * 0.11, h * 0.96),
        topLeft: Radius.circular(w * 0.055),
        topRight: Radius.circular(w * 0.055),
      );
      c.drawRRect(tower, _fill(0xFF1B0F45));
      c.drawRRect(
        tower,
        Paint()
          ..color = Color(neon[i % 3])
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      var floor = 0;
      for (var y = top + 20; y < h * 0.94; y += 18) {
        // موج نور از پایین برج می‌ره بالا.
        final wave = 0.5 + 0.5 * sin(2 * pi * (_t * 10 + floor / 6 + i / 6));
        floor++;
        c.drawRect(
          Rect.fromLTWH(x + 7, y, w * 0.11 - 14, 3),
          Paint()
            ..color = Color(neon[i % 3]).withValues(alpha: 0.35 + 0.65 * wave),
        );
      }
    }
    void pod(double x, double y, int glow) {
      _rect(c, x - 26, y + 3, 26, 2, glow);
      c.drawOval(Rect.fromLTWH(x, y - 4, 34, 14), _fill(0xFFE8E6FF));
      c.drawOval(Rect.fromLTWH(x + 16, y - 2, 12, 7), _fill(glow));
    }

    pod(_drift(w * 0.55, w, 2), h * 0.17 + sin(2 * pi * _t * 4) * 6,
        0xFF38E8FF);
    pod(_drift(w * 0.14, w, 3), h * 0.72 + sin(2 * pi * _t * 6) * 4,
        0xFFFF4FD8);
    _rect(c, 0, h * 0.96, w, h * 0.04, 0xFF0D0628);
    _rect(c, 0, h * 0.96, w, 2, 0xFF38E8FF);
  }

  @override
  bool shouldRepaint(ArenaScene oldDelegate) =>
      oldDelegate.arena != arena || oldDelegate.motion != motion;
}
