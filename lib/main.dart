import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'features/home/home_page.dart';

void main() => runApp(const BardashtApp());

/// ریشه برنامه: فارسی، راست‌به‌چپ، تم روشن/تیره بر اساس سیستم.
class BardashtApp extends StatelessWidget {
  const BardashtApp({super.key});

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
      home: const HomePage(),
    );
  }
}
