/// نوع‌های فیلد نسخه اول. هر نوع بعداً در پوشه جدا (field_types/) رندر خودش را می‌گیرد.
enum FieldType {
  text('text', 'متن'),
  code('code', 'کد'),
  integer('integer', 'عدد صحیح'),
  decimal('decimal', 'عدد اعشاری'),
  singleChoice('singleChoice', 'انتخاب تکی'),
  multiChoice('multiChoice', 'انتخاب چندتایی'),
  yesNo('yesNo', 'بله/خیر'),
  date('date', 'تاریخ'),
  location('location', 'موقعیت GPS'),
  photo('photo', 'عکس');

  const FieldType(this.id, this.label);

  /// شناسه پایدار برای ذخیره در دیتابیس (هیچ‌وقت عوضش نکن).
  final String id;

  /// نام فارسی برای نمایش.
  final String label;

  bool get usesValueList => this == singleChoice || this == multiChoice;

  static FieldType fromId(String id) {
    for (final t in FieldType.values) {
      if (t.id == id) return t;
    }
    throw FormatException('نوع فیلد ناشناخته: $id');
  }
}
