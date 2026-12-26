import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/domain/field_def.dart';
import 'package:bardasht/domain/field_type.dart';
import 'package:bardasht/domain/form_template.dart';
import 'package:bardasht/domain/record_data.dart';
import 'package:bardasht/export/photo_bundle.dart';
import 'package:bardasht/export/share_export.dart';
import 'package:bardasht/field_types/field_input.dart';
import 'package:bardasht/field_types/photo_store.dart';
import 'package:bardasht/field_types/registry.dart';

final Uint8List _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

class _FakeStore implements PhotoStore {
  @override
  Future<String?> add({required bool camera}) async => 'a.jpg';

  @override
  Future<Uint8List?> read(String name) async => name == 'a.jpg' ? _png : null;
}

const _photo = FieldDef(key: 'Aks', label: 'عکس', type: FieldType.photo);
const _template = FormTemplate(id: 't', name: 't', sections: [
  SectionDef(title: 's', fields: [_photo]),
]);

RecordData _record(Map<String, String> values) => RecordData(
      templateId: 't',
      values: values,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

void main() {
  setUp(() {
    final original = photoStore;
    photoStore = _FakeStore();
    addTearDown(() => photoStore = original);
  });

  test('بدون عکس فایل‌ها عوض نمی‌شن، با عکس zip می‌شه', () async {
    const files = [
      ExportFile('x.csv', [1], 'text/csv'),
      ExportFile('schema.ini', [2], 'text/plain'),
    ];
    final plain = await bundlePhotos(_template, [_record({})], files);
    expect(plain.files, files);

    final zipped = await bundlePhotos(
      _template,
      [_record({'Aks': 'a.jpg'}), _record({'Aks': 'gone.jpg'})],
      files,
    );
    expect(zipped.missing, 1);
    expect(zipped.files.single.name, 'x.zip');
    final archive = ZipDecoder().decodeBytes(zipped.files.single.bytes);
    expect(archive.files.map((f) => f.name),
        ['x.csv', 'schema.ini', 'photos/a.jpg']);
  });

  testWidgets('گرفتن و برداشتن عکس', (tester) async {
    String? value;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => buildFieldInput(FieldInputArgs(
            field: _photo,
            value: value,
            onChanged: (v) => setState(() => value = v),
          )),
        ),
      ),
    ));
    await tester.tap(find.byKey(const ValueKey('photo_camera_Aks')));
    await tester.pumpAndSettle();
    expect(value, 'a.jpg');
    expect(find.byType(Image), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('photo_remove_Aks')));
    await tester.pumpAndSettle();
    expect(value, isNull);
  });
}
