import '../domain/field_def.dart';
import '../domain/field_type.dart';
import '../domain/form_template.dart';
import 'default_value_lists.dart';

const String landUseTemplateId = 'landuse_building_v1';

/// قالب‌های پیش‌فرض. کاربر می‌تونه خودش قالب جدید بسازه یا اینا رو تغییر بده.
List<FormTemplate> defaultTemplates() => const [
      FormTemplate(
        id: landUseTemplateId,
        name: 'برداشت کاربری و ساختمان',
        description: 'قالب نمونه کارگاه شهرسازی. کدها از راهنمای کاربری کارگاه گرفته شده.',
        sections: [
          SectionDef(title: 'شناسه قطعه', fields: [
            FieldDef(
              key: 'Hoze',
              label: 'حوزه',
              type: FieldType.code,
              carryOver: true,
              isRequired: true,
              fixedPerProject: true,
              hint: 'مثلاً ۱۱',
            ),
            FieldDef(
              key: 'Block',
              label: 'بلوک',
              type: FieldType.code,
              carryOver: true,
              isRequired: true,
              hint: 'مثلاً ۰۱',
            ),
            FieldDef(
              key: 'Ghete',
              label: 'قطعه',
              type: FieldType.code,
              carryOver: true,
              isRequired: true,
              hint: 'مثلاً ۰۴۶',
            ),
            FieldDef(
              key: 'Makan',
              label: 'مکان',
              type: FieldType.code,
              isRequired: true,
              defaultValue: '00',
              hint: '۰۰ یعنی خود زمین، ۰۱ و ۰۲ و … هر ساختمان یا کاربری',
            ),
            FieldDef(
              key: 'Tarsim',
              label: 'اسم برداشت‌کننده',
              type: FieldType.text,
              fixedPerProject: true,
              carryOver: true,
            ),
          ]),
          SectionDef(title: 'مشخصات ساختمان', fields: [
            FieldDef(key: 'Tabaghe', label: 'تعداد طبقات', type: FieldType.integer),
            FieldDef(
              key: 'Vahed_M',
              label: 'تعداد واحد مسکونی',
              type: FieldType.integer,
              unit: 'واحد',
            ),
            FieldDef(
              key: 'Keyfiat',
              label: 'کیفیت ساختمان',
              type: FieldType.singleChoice,
              valueListId: ListIds.quality,
            ),
            FieldDef(
              key: 'Masaleh',
              label: 'مصالح بنا',
              type: FieldType.singleChoice,
              valueListId: ListIds.materials,
            ),
            FieldDef(
              key: 'Omr',
              label: 'عمر بنا',
              type: FieldType.singleChoice,
              valueListId: ListIds.age,
            ),
          ]),
          SectionDef(title: 'کاربری طبقات', fields: [
            FieldDef(
              key: 'L_U',
              label: 'کاربری زیرزمین',
              type: FieldType.singleChoice,
              valueListId: ListIds.landUse,
            ),
            FieldDef(key: 'T_U', label: 'تعداد واحد زیرزمین', type: FieldType.integer),
            FieldDef(
              key: 'L_0',
              label: 'کاربری همکف',
              type: FieldType.singleChoice,
              valueListId: ListIds.landUse,
            ),
            FieldDef(key: 'T_0', label: 'تعداد واحد همکف', type: FieldType.integer),
            FieldDef(
              key: 'L_1',
              label: 'کاربری طبقه اول',
              type: FieldType.singleChoice,
              valueListId: ListIds.landUse,
            ),
            FieldDef(key: 'T_1', label: 'تعداد واحد طبقه اول', type: FieldType.integer),
            FieldDef(
              key: 'L_2',
              label: 'کاربری طبقه دوم',
              type: FieldType.singleChoice,
              valueListId: ListIds.landUse,
            ),
            FieldDef(key: 'T_2', label: 'تعداد واحد طبقه دوم', type: FieldType.integer),
            FieldDef(
              key: 'L_3',
              label: 'کاربری طبقه سوم',
              type: FieldType.singleChoice,
              valueListId: ListIds.landUse,
            ),
            FieldDef(key: 'T_3', label: 'تعداد واحد طبقه سوم', type: FieldType.integer),
            FieldDef(
              key: 'L_B',
              label: 'کاربری بام',
              type: FieldType.singleChoice,
              valueListId: ListIds.landUse,
            ),
            FieldDef(key: 'T_B', label: 'تعداد واحد بام', type: FieldType.integer),
          ]),
          SectionDef(title: 'کاربری و مالکیت', fields: [
            FieldDef(key: 'No_Name', label: 'اسم یا نوع کاربری', type: FieldType.text),
            FieldDef(
              key: 'Amalkard',
              label: 'عملکرد',
              type: FieldType.singleChoice,
              valueListId: ListIds.function,
            ),
            FieldDef(
              key: 'Faal',
              label: 'فعالیت',
              type: FieldType.singleChoice,
              valueListId: ListIds.activity,
            ),
            FieldDef(
              key: 'Malekiat',
              label: 'مالکیت',
              type: FieldType.singleChoice,
              valueListId: ListIds.ownership,
            ),
            FieldDef(key: 'Tozih', label: 'توضیحات', type: FieldType.text),
          ]),
        ],
      ),
    ];
