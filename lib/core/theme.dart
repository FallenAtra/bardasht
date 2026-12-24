import 'package:flutter/material.dart';

const String appFontFamily = 'Vazirmatn';
const Color appSeedColor = Color(0xFF2E7D6B);

/// تم پایه برنامه (Material 3). در مرحله‌های بعد قابل تغییر توسط کاربر می‌شود.
ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: appSeedColor,
    brightness: brightness,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: appFontFamily,
  );
}
