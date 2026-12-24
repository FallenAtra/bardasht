import 'package:flutter_test/flutter_test.dart';

import 'package:bardasht/presets/default_templates.dart';
import 'package:bardasht/presets/default_value_lists.dart';

void main() {
  final lists = {for (final l in defaultValueLists()) l.id: l};

  test('همه فهرست‌ها کد یکتا دارند', () {
    for (final l in lists.values) {
      final codes = l.items.map((i) => i.code).toList();
      expect(codes.toSet().length, codes.length, reason: l.name);
    }
  });

  test('کدهای کاربری مطابق راهنمای کارگاه است', () {
    final land = lists[ListIds.landUse]!;
    expect(land.items.length, 28);
    expect(land.labelFor('10'), 'مسکونی');
    expect(land.labelFor('11'), 'بایر');
    expect(land.labelFor('44'), 'متوسطه');
    expect(land.labelFor('21-1'), 'شرکت کشت و صنعت');
    expect(land.labelFor('222'), 'شبکه دسترسی');
    expect(land.labelFor('999'), isNull);
  });

  test('کیفیت، مصالح و عمر مطابق راهنما هستند', () {
    expect(lists[ListIds.quality]!.items.map((i) => i.code), ['1', '2', '3', '4', '5']);
    expect(lists[ListIds.materials]!.items.map((i) => i.code), ['A', 'B', 'C', 'D', 'E']);
    expect(lists[ListIds.age]!.items.map((i) => i.code), ['1', '2', '3', '4', '5']);
    expect(lists[ListIds.quality]!.labelFor('1'), 'نوساز');
    expect(lists[ListIds.materials]!.labelFor('B'), 'اسکلت فلزی یا بتنی');
  });

  test('فقط فهرست‌های بدون راهنما حدسی علامت خورده‌اند', () {
    final provisional = {
      for (final l in lists.values)
        if (l.provisional) l.id,
    };
    expect(provisional, {ListIds.function, ListIds.activity, ListIds.ownership});
  });

  test('کلیدهای قالب پیش‌فرض با ستون‌های جدول نمونه یکی است', () {
    final keys = defaultTemplates().first.allFields.map((f) => f.key).toSet();
    expect(keys, {
      'Hoze', 'Block', 'Ghete', 'Makan', 'Tarsim',
      'Tabaghe', 'Vahed_M', 'Keyfiat', 'Masaleh', 'Omr',
      'No_Name', 'Amalkard', 'Faal', 'Malekiat', 'Tozih',
      'L_U', 'T_U', 'L_0', 'T_0', 'L_1', 'T_1', 'L_2', 'T_2', 'L_3', 'T_3', 'L_B', 'T_B',
    });
  });

  test('حوزه و برداشت‌کننده ثابت برای پروژه‌اند', () {
    final fixed = defaultTemplates()
        .first
        .allFields
        .where((f) => f.fixedPerProject)
        .map((f) => f.key)
        .toSet();
    expect(fixed, {'Hoze', 'Tarsim'});
  });

  test('حوزه، بلوک، قطعه و برداشت‌کننده برای برداشت بعدی می‌مانند', () {
    final carry = defaultTemplates()
        .first
        .allFields
        .where((f) => f.carryOver)
        .map((f) => f.key)
        .toSet();
    expect(carry, {'Hoze', 'Block', 'Ghete', 'Tarsim'});
  });

  test('فیلدهای شناسه از نوع کد هستند', () {
    final types = {
      for (final f in defaultTemplates().first.allFields) f.key: f.type.id,
    };
    for (final k in ['Hoze', 'Block', 'Ghete', 'Makan']) {
      expect(types[k], 'code', reason: k);
    }
  });
}
