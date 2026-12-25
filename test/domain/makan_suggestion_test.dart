import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/domain/makan_suggestion.dart';
import 'package:bardasht/domain/record_data.dart';

RecordData _r(String ghete, String makan) {
  final t = DateTime(2026);
  return RecordData(
    templateId: 't',
    values: {'Hoze': '11', 'Block': '01', 'Ghete': ghete, 'Makan': makan},
    createdAt: t,
    updatedAt: t,
  );
}

const _parcel = {'Hoze': '11', 'Block': '01', 'Ghete': '046'};

void main() {
  test('قطعه تازه با 00 شروع می‌شود', () {
    expect(suggestMakan([], _parcel), '00');
    expect(suggestMakan([_r('001', '05')], _parcel), '00');
  });

  test('بزرگ‌ترین شماره همان قطعه به‌علاوه یک', () {
    expect(suggestMakan([_r('046', '00'), _r('046', '02'), _r('001', '09')], _parcel), '03');
  });

  test('شناسه ناقص پیشنهادی ندارد', () {
    expect(suggestMakan([], {'Hoze': '11', 'Block': '01'}), isNull);
  });
}
