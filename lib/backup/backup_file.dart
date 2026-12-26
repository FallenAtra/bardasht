import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../data/template_repository.dart';
import '../field_types/photo_store.dart';
import 'backup.dart';

const String _jsonName = 'backup.json';
const String _photoDir = 'photos/';

/// اسم‌هایی که خود اپ برای عکس می‌سازه. هر چیز دیگه‌ای (مثلاً مسیر) رد می‌شه.
final RegExp _photoName = RegExp(r'^IMG_\d+\.jpg$');

/// فایل بکاپ: بدون عکس همون JSON، و با عکس یه zip شامل `backup.json` و پوشه `photos`.
class BackupFile {
  const BackupFile(this.data, this.photos);

  final BackupData data;
  final Map<String, Uint8List> photos;
}

/// [missing] تعداد عکس‌هاییه که فایلشون پیدا نشده.
Future<({List<int> bytes, bool zipped, int missing})> packBackup(
  TemplateRepository repo,
  DateTime now,
) async {
  final text = await buildBackup(repo, now);
  final data = parseBackup(text);
  // همه مقدارها رو می‌گردیم تا عکسِ فیلدهایی که از قالب حذف شدن هم جا نمونه.
  final names = <String>{
    for (final r in data.records) ...r.values.values,
    for (final p in data.projects) ...p.fixedValues.values,
  }.where(_photoName.hasMatch).toList();

  final json = utf8.encode(text);
  if (names.isEmpty) return (bytes: json, zipped: false, missing: 0);

  final archive = Archive()
    ..addFile(ArchiveFile(_jsonName, json.length, json));
  var missing = 0;
  for (final name in names) {
    final bytes = await photoStore.read(name);
    if (bytes == null) {
      missing++;
    } else {
      archive.addFile(ArchiveFile('$_photoDir$name', bytes.length, bytes));
    }
  }
  return (bytes: ZipEncoder().encode(archive), zipped: true, missing: missing);
}

/// کل فایل رو می‌خونه. اگه بکاپ برداشت نباشه [FormatException] می‌ده.
BackupFile openBackup(Uint8List bytes) {
  final isZip = bytes.length > 2 && bytes[0] == 0x50 && bytes[1] == 0x4B;
  if (!isZip) return BackupFile(parseBackup(utf8.decode(bytes)), const {});
  try {
    String? text;
    final photos = <String, Uint8List>{};
    for (final file in ZipDecoder().decodeBytes(bytes).files) {
      if (file.name == _jsonName) {
        text = utf8.decode(file.content as List<int>);
      } else if (file.name.startsWith(_photoDir)) {
        final name = file.name.substring(_photoDir.length);
        if (_photoName.hasMatch(name)) {
          photos[name] = Uint8List.fromList(file.content as List<int>);
        }
      }
    }
    if (text == null) throw const FormatException('no backup.json');
    return BackupFile(parseBackup(text), photos);
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('broken zip');
  }
}

/// اول عکس‌هایی که توی گوشی نیستن، بعد بقیه داده‌ها.
Future<int> restoreBackupFile(TemplateRepository repo, BackupFile backup) async {
  for (final photo in backup.photos.entries) {
    if (await photoStore.read(photo.key) == null) {
      await photoStore.write(photo.key, photo.value);
    }
  }
  return restoreBackup(repo, backup.data);
}
