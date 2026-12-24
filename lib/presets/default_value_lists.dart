import '../domain/value_list.dart';

/// شناسه فهرست‌های پیش‌فرض (توی قالب‌ها با همین شناسه صدا زده می‌شن).
class ListIds {
  static const landUse = 'land_use';
  static const quality = 'quality';
  static const materials = 'materials';
  static const age = 'building_age';
  static const function = 'function';
  static const activity = 'activity';
  static const ownership = 'ownership';
}

/// فهرست‌های کد پیش‌فرض، از «راهنمای کاربری» کارگاه.
/// اونایی که provisional هستن توی راهنما نبودن و فقط حدسن.
List<ValueList> defaultValueLists() => const [
      ValueList(
        id: ListIds.landUse,
        name: 'کد کاربری',
        items: [
          ValueItem('10', 'مسکونی'),
          ValueItem('11', 'بایر'),
          ValueItem('12', 'باغات و کشاورزی'),
          ValueItem('14', 'طبیعی (جنگل)'),
          ValueItem('16', 'در حال ساخت'),
          ValueItem('17', 'اراضی ساحلی'),
          ValueItem('18', 'رودخانه و مسیل'),
          ValueItem('21', 'صنعتی'),
          ValueItem('21-1', 'شرکت کشت و صنعت'),
          ValueItem('22', 'دامداری سنتی'),
          ValueItem('23', 'پرورش نهال و گل و گیاه'),
          ValueItem('24', 'تجاری'),
          ValueItem('25', 'فرهنگی هنری'),
          ValueItem('26', 'مذهبی'),
          ValueItem('27', 'تفریحی گردشگری'),
          ValueItem('28', 'درمانی'),
          ValueItem('30', 'ورزشی'),
          ValueItem('31', 'اداری انتظامی'),
          ValueItem('32', 'پارک و فضای سبز'),
          ValueItem('34', 'تاسیسات شهری'),
          ValueItem('35', 'تجهیزات شهری'),
          ValueItem('42', 'دبستان'),
          ValueItem('43', 'راهنمایی'),
          ValueItem('44', 'متوسطه'),
          ValueItem('45', 'سایر مراکز آموزشی'),
          ValueItem('52', 'انبار'),
          ValueItem('222', 'شبکه دسترسی'),
          ValueItem('223', 'رفیوژ'),
        ],
      ),
      ValueList(
        id: ListIds.quality,
        name: 'کیفیت ساختمان',
        items: [
          ValueItem('1', 'نوساز'),
          ValueItem('2', 'قابل استفاده'),
          ValueItem('3', 'تعمیری'),
          ValueItem('4', 'تخریبی'),
          ValueItem('5', 'سایر'),
        ],
      ),
      ValueList(
        id: ListIds.materials,
        name: 'مصالح بنا',
        items: [
          ValueItem('A', 'آجر و آهن'),
          ValueItem('B', 'اسکلت فلزی یا بتنی'),
          ValueItem('C', 'آجر یا سنگ یا بلوک و چوب'),
          ValueItem('D', 'خشت یا گل و چوب'),
          ValueItem('E', 'سایر'),
        ],
      ),
      ValueList(
        id: ListIds.age,
        name: 'عمر بنا',
        items: [
          ValueItem('1', '۱ تا ۵ سال'),
          ValueItem('2', '۶ تا ۱۰ سال'),
          ValueItem('3', '۱۱ تا ۳۰ سال'),
          ValueItem('4', '۳۱ تا ۵۰ سال'),
          ValueItem('5', '۵۰ تا ۱۰۰ سال'),
        ],
      ),
      ValueList(
        id: ListIds.function,
        name: 'عملکرد',
        provisional: true,
        items: [
          ValueItem('1', 'ناحیه‌ای'),
          ValueItem('2', 'منطقه‌ای'),
          ValueItem('3', 'شهری'),
        ],
      ),
      ValueList(
        id: ListIds.activity,
        name: 'فعالیت',
        provisional: true,
        items: [
          ValueItem('1', 'فعال'),
          ValueItem('2', 'تعطیل'),
        ],
      ),
      ValueList(
        id: ListIds.ownership,
        name: 'مالکیت',
        provisional: true,
        items: [
          ValueItem('1', 'خصوصی'),
          ValueItem('2', 'نیمه‌خصوصی'),
          ValueItem('3', 'عمومی'),
          ValueItem('4', 'سایر'),
        ],
      ),
    ];
