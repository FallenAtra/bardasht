import 'dart:convert';

import 'package:file_selector/file_selector.dart';

/// متن فایل انتخاب‌شده، یا null اگه کاربر بی‌خیال شد.
typedef BackupPicker = Future<String?> Function();

Future<String?> _pickWithSystem() async {
  // فیلتر نوع فایل نمی‌ذاریم: فایلی که از تلگرام اومده همیشه نوع درست نداره.
  final file = await openFile();
  if (file == null) return null;
  return utf8.decode(await file.readAsBytes());
}

/// توی تست‌ها عوض می‌شه تا فایل‌منیجر گوشی لازم نباشه.
BackupPicker pickBackupFile = _pickWithSystem;
