import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'data/app_database.dart';
import 'data/sqlite_repository.dart';
import 'data/template_repository.dart';
import 'features/home/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await openAppDatabase();
  final repository = SqliteRepository(db);
  await seedDefaultsIfNeeded(repository);
  runApp(BardashtApp(repository: repository));
}

/// ریشه برنامه: فارسی، راست‌به‌چپ، تم روشن/تیره بر اساس سیستم.
class BardashtApp extends StatelessWidget {
  const BardashtApp({super.key, required this.repository});

  final TemplateRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'برداشت',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [Locale('fa', 'IR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: HomePage(repository: repository),
    );
  }
}
