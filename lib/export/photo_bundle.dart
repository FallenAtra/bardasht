import 'package:archive/archive.dart';

import '../domain/field_type.dart';
import '../domain/form_template.dart';
import '../domain/record_data.dart';
import '../field_types/photo_store.dart';
import 'share_export.dart';

/// اگه برداشت‌ها عکس داشته باشن، همه‌چیز یه zip می‌شه: فایل‌های خروجی + پوشه photos.
/// [missing] تعداد عکس‌هاییه که فایلشون پیدا نشده.
Future<({List<ExportFile> files, int missing})> bundlePhotos(
  FormTemplate template,
  List<RecordData> records,
  List<ExportFile> files,
) async {
  final keys = [
    for (final f in template.allFields)
      if (f.type == FieldType.photo) f.key,
  ];
  final names = <String>{
    for (final r in records)
      for (final k in keys)
        if (r.values[k] != null) r.values[k]!,
  };
  if (names.isEmpty) return (files: files, missing: 0);

  final archive = Archive();
  void add(String name, List<int> bytes) =>
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
  for (final f in files) {
    add(f.name, f.bytes);
  }
  var missing = 0;
  for (final name in names) {
    final bytes = await photoStore.read(name);
    if (bytes == null) {
      missing++;
    } else {
      add('photos/$name', bytes);
    }
  }
  final zipName = files.first.name.replaceAll('.csv', '.zip');
  return (
    files: [ExportFile(zipName, ZipEncoder().encode(archive)!, 'application/zip')],
    missing: missing,
  );
}
