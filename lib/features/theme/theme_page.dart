import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/template_repository.dart';

/// عوض کردن تنظیم ظاهر و ذخیره‌اش.
Future<void> saveTheme(TemplateRepository repo, ThemeSettings settings) async {
  themeSettings.value = settings;
  await repo.setMeta(themeMetaKey, settings.encode());
}

const List<int> _swatches = [
  0xFF7B2CBF, // ارغوانی
  0xFF4C1D95, // بنفش سیر
  0xFF9D174D, // آلبالویی
  0xFF7F1D1D, // زرشکی
  0xFFB8860B, // طلایی
  0xFF047857, // زمردی
  0xFF0F766E, // فیروزه‌ای
  0xFF1D4ED8, // لاجوردی
];

class ThemePage extends StatelessWidget {
  const ThemePage({super.key, required this.repository});

  final TemplateRepository repository;

  @override
  Widget build(BuildContext context) {
    final titles = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: const Text('ظاهر برنامه')),
      body: ValueListenableBuilder<ThemeSettings>(
        valueListenable: themeSettings,
        builder: (context, settings, _) {
          void apply(ThemeSettings s) => saveTheme(repository, s);
          final custom = settings.presetId == customThemeId;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SwitchListTile(
                key: const ValueKey('sun_switch'),
                title: const Text('حالت آفتاب'),
                subtitle: const Text('این گزینه توی صفحه ثبت برداشتا هم هست'),
                value: settings.sun,
                onChanged: (v) => apply(settings.copyWith(sun: v)),
              ),
              const SizedBox(height: 8),
              Text('تم‌ها', style: titles),
              for (final p in themePresets)
                if (p.id != sunPreset.id)
                  Card(
                    child: ListTile(
                      key: ValueKey('theme_${p.id}'),
                      leading: _Preview(preset: p),
                      title: Text(p.name),
                      subtitle: Text(p.about),
                      trailing: !settings.sun && settings.presetId == p.id
                          ? const Icon(Icons.check_circle)
                          : null,
                      onTap: () =>
                          apply(settings.copyWith(presetId: p.id, sun: false)),
                    ),
                  ),
              const SizedBox(height: 16),
              Text('رنگ دلخواه', style: titles),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in _swatches)
                    InkWell(
                      key: ValueKey('swatch_$c'),
                      customBorder: const CircleBorder(),
                      onTap: () => apply(settings.copyWith(
                          presetId: customThemeId, customColor: c, sun: false)),
                      child: CircleAvatar(
                        radius: 22,
                        backgroundColor: Color(c),
                        child: custom && settings.customColor == c
                            ? const Icon(Icons.check, color: Colors.white)
                            : null,
                      ),
                    ),
                ],
              ),
              _HueSlider(
                color: settings.customColor,
                onPicked: (c) => apply(settings.copyWith(
                    presetId: customThemeId, customColor: c, sun: false)),
              ),
              if (!settings.sun && settings.preset.brightness == null) ...[
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('مثل گوشی')),
                    ButtonSegment(value: ThemeMode.light, label: Text('روشن')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('تیره')),
                  ],
                  selected: {settings.mode},
                  onSelectionChanged: (s) =>
                      apply(settings.copyWith(mode: s.first)),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// سه تا دایره کوچیک که رنگ‌های تم رو نشون می‌دن.
class _Preview extends StatelessWidget {
  const _Preview({required this.preset});

  final ThemePreset preset;

  @override
  Widget build(BuildContext context) {
    final colors = [
      preset.background ?? Theme.of(context).colorScheme.surface,
      preset.primary ?? preset.seed,
      preset.secondary ?? preset.seed.withValues(alpha: 0.5),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final c in colors)
          Container(
            width: 16,
            height: 32,
            decoration: BoxDecoration(
              color: c,
              border: Border.all(color: Theme.of(context).colorScheme.outline),
            ),
          ),
      ],
    );
  }
}

/// طیف رنگ؛ وقتی انگشت رو برداری اعمال می‌شه.
class _HueSlider extends StatefulWidget {
  const _HueSlider({required this.color, required this.onPicked});

  final int color;
  final ValueChanged<int> onPicked;

  @override
  State<_HueSlider> createState() => _HueSliderState();
}

class _HueSliderState extends State<_HueSlider> {
  double? _drag;

  Color _at(double hue) => HSVColor.fromAHSV(1, hue, 0.75, 0.65).toColor();

  @override
  Widget build(BuildContext context) {
    final hue = _drag ?? HSVColor.fromColor(Color(widget.color)).hue;
    return Slider(
      max: 359,
      value: hue.clamp(0, 359).toDouble(),
      activeColor: _at(hue),
      thumbColor: _at(hue),
      onChanged: (v) => setState(() => _drag = v),
      onChangeEnd: (v) {
        setState(() => _drag = null);
        widget.onPicked(_at(v).toARGB32());
      },
    );
  }
}
