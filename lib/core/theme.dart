import 'dart:convert';

import 'package:flutter/material.dart';

const String appFontFamily = 'Vazirmatn';

/// کلید ذخیره تنظیم ظاهر توی جدول meta.
const String themeMetaKey = 'theme';

/// شناسه تم «رنگ دلخواه».
const String customThemeId = 'custom';

/// یه تم آماده. اگه [brightness] خالی باشه، روشن/تیره‌اش دست کاربره.
class ThemePreset {
  const ThemePreset({
    required this.id,
    required this.name,
    required this.about,
    required this.seed,
    this.brightness,
    this.primary,
    this.secondary,
    this.background,
    this.card,
    this.text,
    this.highContrast = false,
  });

  final String id;
  final String name;
  final String about;
  final Color seed;
  final Brightness? brightness;
  final Color? primary;
  final Color? secondary;
  final Color? background;
  final Color? card;
  final Color? text;

  /// برای آفتاب تند: مشکی روی سفید با خط‌های کلفت.
  final bool highContrast;
}

const ThemePreset sunPreset = ThemePreset(
  id: 'sun',
  name: 'آفتاب',
  about: 'کنتراست بالا برای زیر آفتاب تند',
  seed: Color(0xFF3D0066),
  brightness: Brightness.light,
  primary: Color(0xFF3D0066),
  secondary: Color(0xFF5C3B00),
  background: Color(0xFFFFFFFF),
  card: Color(0xFFFFFFFF),
  text: Color(0xFF000000),
  highContrast: true,
);

/// اولی پیش‌فرضه.
const List<ThemePreset> themePresets = [
  ThemePreset(
    id: 'amethyst_night',
    name: 'ارغوان شب',
    about: 'تیره، بنفش و طلایی',
    seed: Color(0xFF8B5CF6),
    brightness: Brightness.dark,
    primary: Color(0xFFB79CFF),
    secondary: Color(0xFFE6C27A),
    background: Color(0xFF16131F),
    card: Color(0xFF231E33),
    text: Color(0xFFEDE9F7),
  ),
  ThemePreset(
    id: 'royal',
    name: 'بنفش سلطنتی',
    about: 'روشن، ارغوانی با رگه طلایی',
    seed: Color(0xFF5B2A86),
    brightness: Brightness.light,
    primary: Color(0xFF5B2A86),
    secondary: Color(0xFF8A6516),
    background: Color(0xFFF8F4FC),
    card: Color(0xFFFFFFFF),
    text: Color(0xFF231A2E),
  ),
  ThemePreset(
    id: 'blueprint',
    name: 'بلوپرینت',
    about: 'نقشه آبی مهندسی',
    seed: Color(0xFF1C6EA4),
    brightness: Brightness.dark,
    primary: Color(0xFF7FD4FF),
    secondary: Color(0xFFFFD166),
    background: Color(0xFF0E2A47),
    card: Color(0xFF163A5F),
    text: Color(0xFFEAF4FF),
  ),
  ThemePreset(
    id: 'tracing',
    name: 'کاغذ کالک',
    about: 'کاغذ نقشه‌کشی با جوهر سبزآبی و آجری',
    seed: Color(0xFF1F5F6B),
    brightness: Brightness.light,
    primary: Color(0xFF1F5F6B),
    secondary: Color(0xFF9A4A26),
    background: Color(0xFFF3ECDB),
    card: Color(0xFFFBF7EC),
    text: Color(0xFF2B2620),
  ),
  ThemePreset(
    id: 'simple',
    name: 'ساده',
    about: 'خنثی و خلوت',
    seed: Color(0xFF546E7A),
  ),
  sunPreset,
];

/// انتخاب کاربر برای ظاهر اپ.
class ThemeSettings {
  const ThemeSettings({
    this.presetId = 'amethyst_night',
    this.customColor = 0xFF7B2CBF,
    this.mode = ThemeMode.system,
    this.sun = false,
  });

  final String presetId;

  /// رنگ دلخواه (ARGB).
  final int customColor;

  /// فقط برای تم‌هایی که روشن/تیره‌شون ثابت نیست.
  final ThemeMode mode;

  /// دکمه خورشید: موقتاً تم «آفتاب» روی انتخاب اصلی می‌شینه.
  final bool sun;

  ThemeSettings copyWith({
    String? presetId,
    int? customColor,
    ThemeMode? mode,
    bool? sun,
  }) =>
      ThemeSettings(
        presetId: presetId ?? this.presetId,
        customColor: customColor ?? this.customColor,
        mode: mode ?? this.mode,
        sun: sun ?? this.sun,
      );

  ThemePreset get preset {
    if (sun) return sunPreset;
    if (presetId == customThemeId) {
      return ThemePreset(
        id: customThemeId,
        name: 'رنگ دلخواه',
        about: '',
        seed: Color(customColor),
      );
    }
    return themePresets.firstWhere(
      (p) => p.id == presetId,
      orElse: () => themePresets.first,
    );
  }

  String encode() => jsonEncode({
        'preset': presetId,
        'color': customColor,
        'mode': mode.name,
        'sun': sun,
      });

  static ThemeSettings decode(String? text) {
    if (text == null) return const ThemeSettings();
    try {
      final json = jsonDecode(text) as Map<String, dynamic>;
      return ThemeSettings(
        presetId: json['preset'] as String,
        customColor: json['color'] as int,
        mode: ThemeMode.values.byName(json['mode'] as String),
        sun: json['sun'] as bool,
      );
    } catch (_) {
      return const ThemeSettings();
    }
  }
}

/// تنظیم فعلی. با تغییرش کل اپ دوباره رنگ می‌شه.
final ValueNotifier<ThemeSettings> themeSettings =
    ValueNotifier(const ThemeSettings());

ThemeData buildTheme(ThemePreset preset, Brightness systemBrightness) {
  final brightness = preset.brightness ?? systemBrightness;
  var scheme = ColorScheme.fromSeed(
    seedColor: preset.seed,
    brightness: brightness,
    // رنگ دلخواه تا حد ممکن همونی بمونه که کاربر زده.
    dynamicSchemeVariant: preset.id == customThemeId
        ? DynamicSchemeVariant.fidelity
        : DynamicSchemeVariant.tonalSpot,
  );

  final background = preset.background;
  final card = preset.card;
  final text = preset.text;
  if (background != null && card != null && text != null) {
    final onAccent =
        brightness == Brightness.dark ? background : const Color(0xFFFFFFFF);
    Color raised(double t) => Color.lerp(card, text, t)!;
    scheme = scheme.copyWith(
      primary: preset.primary,
      onPrimary: onAccent,
      secondary: preset.secondary,
      onSecondary: onAccent,
      tertiary: preset.secondary,
      onTertiary: onAccent,
      surface: background,
      onSurface: text,
      onSurfaceVariant:
          preset.highContrast ? text : Color.lerp(text, background, 0.25),
      surfaceContainerLowest: background,
      surfaceContainerLow: card,
      surfaceContainer: raised(0.02),
      surfaceContainerHigh: raised(0.04),
      surfaceContainerHighest: raised(0.08),
      outline: preset.highContrast ? text : null,
      outlineVariant: preset.highContrast ? text : null,
    );
  }

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: appFontFamily,
  );
  if (!preset.highContrast) {
    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.primary,
      ),
    );
  }
  return base.copyWith(
    // متن‌ها یه‌کم پررنگ‌تر تا زیر آفتاب خونده بشن.
    textTheme: base.textTheme.copyWith(
      bodyLarge: base.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      bodyMedium:
          base.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      bodySmall: base.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      enabledBorder: OutlineInputBorder(borderSide: BorderSide(width: 2)),
    ),
    cardTheme: const CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(width: 2),
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
  );
}
