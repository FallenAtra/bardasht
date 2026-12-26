import 'dart:convert';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

import '../domain/form_template.dart';
import '../domain/record_data.dart';
import 'csv_export.dart';

/// یه فایل خروجی: اسم و محتوا.
class ExportFile {
  const ExportFile(this.name, this.bytes, this.mimeType);

  final String name;
  final List<int> bytes;
  final String mimeType;
}

String _two(int n) => n.toString().padLeft(2, '0');

/// فایل CSV و `schema.ini` کنارش. اسم فایل انگلیسیه تا ArcGIS گیر نده.
List<ExportFile> buildExportFiles(
  FormTemplate template,
  List<RecordData> records,
  DateTime now,
) {
  final csvName = 'bardasht_${now.year}${_two(now.month)}${_two(now.day)}_'
      '${_two(now.hour)}${_two(now.minute)}.csv';
  return [
    ExportFile(csvName, encodeCsv(buildCsv(template, records)), 'text/csv'),
    ExportFile(
      'schema.ini',
      utf8.encode(buildSchemaIni(template, csvName)),
      'text/plain',
    ),
  ];
}

typedef ExportSharer = Future<void> Function(List<ExportFile> files);

Future<void> _shareWithSystem(List<ExportFile> files) async {
  await SharePlus.instance.share(ShareParams(
    files: [
      for (final f in files)
        XFile.fromData(Uint8List.fromList(f.bytes), mimeType: f.mimeType),
    ],
    fileNameOverrides: [for (final f in files) f.name],
  ));
}

/// توی تست‌ها عوض می‌شه تا منوی اشتراک‌گذاری گوشی لازم نباشه.
ExportSharer shareExport = _shareWithSystem;
