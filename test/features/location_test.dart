import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/domain/field_def.dart';
import 'package:bardasht/domain/field_type.dart';
import 'package:bardasht/domain/form_template.dart';
import 'package:bardasht/domain/geo_point.dart';
import 'package:bardasht/domain/record_data.dart';
import 'package:bardasht/export/csv_export.dart';
import 'package:bardasht/field_types/field_input.dart';
import 'package:bardasht/field_types/location_source.dart';
import 'package:bardasht/field_types/registry.dart';

const _gps = FieldDef(key: 'GPS', label: 'موقعیت', type: FieldType.location);

void main() {
  test('خوندن و نوشتن نقطه', () {
    final p = GeoPoint.tryParse(const GeoPoint(36.5, 53.05, 4).encode())!;
    expect([p.lat, p.lon, p.accuracy], [36.5, 53.05, 4]);
    for (final bad in ['', '1', 'a,b', '91,0', '0,181', '1,2,3,4']) {
      expect(GeoPoint.tryParse(bad), isNull, reason: bad);
    }
  });

  test('خروجی: X طول و Y عرض، با اسم ستون یکتا', () {
    const template = FormTemplate(id: 't', name: 't', sections: [
      SectionDef(title: 's', fields: [
        _gps,
        FieldDef(key: 'gps_x', label: 'x', type: FieldType.text),
        FieldDef(key: 'LongKey123', label: 'y', type: FieldType.location),
      ]),
    ]);
    final now = DateTime(2026);
    final csv = buildCsv(template, [
      RecordData(
        templateId: 't',
        values: const {'GPS': '36.5,53.05,4.0'},
        createdAt: now,
        updatedAt: now,
      ),
    ]);
    expect(
      csv,
      'GPS_X2,GPS_Y,GPS_A,gps_x,LongKey1_X,LongKey1_Y,LongKey1_A\r\n'
      '53.0500000,36.5000000,4.0,,,,\r\n',
    );
    expect(buildSchemaIni(template, 'a.csv'), contains('Col2=GPS_Y Double'));
  });

  testWidgets('دکمه ثبت موقعیت و خطا', (tester) async {
    final original = readLocation;
    addTearDown(() => readLocation = original);
    String? value;
    Widget app() => MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => buildFieldInput(FieldInputArgs(
                field: _gps,
                value: value,
                onChanged: (v) => setState(() => value = v),
              )),
            ),
          ),
        );

    readLocation = () async => throw const LocationFailure('خاموشه');
    await tester.pumpWidget(app());
    await tester.tap(find.byKey(const ValueKey('location_get_GPS')));
    await tester.pumpAndSettle();
    expect(find.text('خاموشه'), findsOneWidget);
    expect(value, isNull);

    readLocation = () async => const GeoPoint(36.5, 53.05, 4);
    await tester.tap(find.byKey(const ValueKey('location_get_GPS')));
    await tester.pumpAndSettle();
    expect(value, '36.5000000,53.0500000,4.0');
  });
}
