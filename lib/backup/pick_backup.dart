import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

/// محتوای فایل انتخاب‌شده، یا null اگه کاربر بی‌خیال شد.
typedef BackupPicker = Future<Uint8List?> Function();

Future<Uint8List?> _pickWithSystem() async {
  // فیلتر نوع فایل نمی‌ذاریم: فایلی که از تلگرام اومده همیشه نوع درست نداره.
  final file = await openFile();
  return file?.readAsBytes();
}

/// توی تست‌ها عوض می‌شه تا فایل‌منیجر گوشی لازم نباشه.
BackupPicker pickBackupFile = _pickWithSystem;
