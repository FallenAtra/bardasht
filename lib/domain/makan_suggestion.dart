import 'record_data.dart';

const String makanKey = 'Makan';

/// فیلدهایی که با هم یه «قطعه» رو مشخص می‌کنن.
const List<String> parcelKeys = ['Hoze', 'Block', 'Ghete'];

/// شماره `Makan` بعدی برای همین قطعه: اگه هنوز چیزی ثبت نشده `00` (خود زمین)،
/// وگرنه بزرگ‌ترین شماره + ۱. اگه شناسه قطعه کامل نیست null.
String? suggestMakan(Iterable<RecordData> records, Map<String, String?> values) {
  final parcel = [for (final k in parcelKeys) values[k]?.trim() ?? ''];
  if (parcel.any((v) => v.isEmpty)) return null;

  var highest = -1;
  for (final r in records) {
    var same = true;
    for (var i = 0; i < parcelKeys.length; i++) {
      if (r.values[parcelKeys[i]] != parcel[i]) same = false;
    }
    if (!same) continue;
    final n = int.tryParse(r.values[makanKey] ?? '');
    if (n != null && n > highest) highest = n;
  }
  return (highest + 1).toString().padLeft(2, '0');
}
