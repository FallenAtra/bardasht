import 'package:flutter/material.dart';

const List<({String title, List<String> steps})> _topics = [
  (
    title: 'خروجی گرفتن',
    steps: [
      'برداشت‌های پروژه یا قالب رو باز کن و دکمه‌ی اشتراک‌گذاری بالا رو بزن.',
      'بفرستش به Saved Messages تلگرام و روی لپ‌تاپ بگیرش.',
      'دو تا فایل داری (CSV و schema.ini) که باید توی یه پوشه باشن. اسم دومی دقیقاً schema.ini، نه schema (1).ini.',
      'اگه عکس داشته باشی یه zip می‌گیری. اول Extract کن.',
      'CSV رو با اکسل باز و ذخیره نکن؛ صفر اول کدها مثل 046 می‌پره.',
    ],
  ),
  (
    title: 'استفاده توی ArcMap',
    steps: [
      'با Add Data فایل CSV رو اضافه کن.',
      'اگه GPS داری: راست‌کلیک روی جدول، Display XY Data. ‏X ستونیه که آخرش _X داره و Y اونی که _Y داره. سیستم مختصات WGS 1984.',
      'برای شیپ‌فایل شدن نقطه‌ها: راست‌کلیک روی لایه‌ی ساخته‌شده، Data و بعد Export Data.',
      'برای وصل کردن به قطعه‌ها: راست‌کلیک روی لایه‌ی قطعه‌ها و Joins and Relates. هر دو طرف یه ستون کد مشترک لازم دارن.',
      'هر قطعه ممکنه چند سطر داشته باشه (چند Makan). Join فقط یکی‌شون رو میاره؛ برای دیدن همه Relate بزن.',
    ],
  ),
  (
    title: 'استفاده توی QGIS',
    steps: [
      'از Layer گزینه‌ی Add Delimited Text Layer رو بزن و CSV رو انتخاب کن.',
      'کدهایی مثل Ghete و Block و Makan رو نوع Text بذار تا صفرشون نپره.',
      'اگه GPS داری X و Y رو انتخاب کن و CRS رو EPSG:4326 بذار، وگرنه No geometry.',
    ],
  ),
  (
    title: 'برداشت سریع',
    steps: [
      'پروژه بساز؛ فیلدهای ثابت (مثل حوزه) یه بار پر می‌شن.',
      '«ذخیره و بعدی» بلوک و قطعه رو نگه می‌داره.',
      'Makan خودکار پیشنهاد می‌شه: 00 برای قطعه‌ی جدید و بعدش 01، 02 و ... . اگه لازمه عوضش کن.',
      'زیر آفتاب، دکمه‌ی خورشید بالای فرم رو بزن.',
    ],
  ),
  (
    title: 'بکاپ',
    steps: [
      'از منوی سه‌نقطه‌ی خانه «گرفتن بکاپ» رو بزن و فایل رو جای امن نگه دار.',
      'قبل از پاک کردن برنامه یا عوض کردن گوشی حتماً بکاپ بگیر.',
      'بازیابی چیزی رو پاک نمی‌کنه، ولی قالب‌ها و پروژه‌های یکسان رو با نسخه‌ی بکاپ عوض می‌کنه.',
    ],
  ),
];

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('راهنما')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final t in _topics)
            Card(
              child: ExpansionTile(
                title: Text(t.title),
                shape: const Border(),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final s in t.steps)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• '),
                          Expanded(child: Text(s)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
