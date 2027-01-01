import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'data/app_database.dart';
import 'data/sqlite_repository.dart';
import 'data/template_repository.dart';
import 'features/help/intro_page.dart';
import 'features/home/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await openAppDatabase();
  final repository = SqliteRepository(db);
  await seedDefaultsIfNeeded(repository);
  // برداشت فقط توی پروژه‌ست؛ بدون پروژه‌ها دیگه جایی دیده نمی‌شن.
  await repository.deleteLooseRecords();
  final showIntro = await repository.getMeta(introMetaKey) == null;
  runApp(BardashtApp(repository: repository, showIntro: showIntro));
}

/// ریشه برنامه: فارسی، راست‌به‌چپ، با تمی که کاربر انتخاب کرده.
class BardashtApp extends StatefulWidget {
  const BardashtApp({
    super.key,
    required this.repository,
    this.showIntro = false,
  });

  final TemplateRepository repository;

  /// معرفی بار اول.
  final bool showIntro;

  @override
  State<BardashtApp> createState() => _BardashtAppState();
}

class _BardashtAppState extends State<BardashtApp> {
  late bool _intro = widget.showIntro;

  void _finishIntro() {
    widget.repository.setMeta(introMetaKey, '1');
    setState(() => _intro = false);
  }

  @override
  void initState() {
    super.initState();
    themeSettings.value = const ThemeSettings();
    widget.repository.getMeta(themeMetaKey).then((saved) {
      if (mounted) themeSettings.value = ThemeSettings.decode(saved);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeSettings>(
      valueListenable: themeSettings,
      builder: (context, settings, _) => MaterialApp(
        title: 'برداشت',
        debugShowCheckedModeBanner: false,
        locale: const Locale('fa', 'IR'),
        supportedLocales: const [Locale('fa', 'IR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: buildTheme(settings.preset, Brightness.light),
        darkTheme: buildTheme(settings.preset, Brightness.dark),
        themeMode: settings.sun ? ThemeMode.light : settings.mode,
        home: _intro
            ? IntroPage(onDone: _finishIntro)
            : HomePage(repository: widget.repository),
      ),
    );
  }
}
