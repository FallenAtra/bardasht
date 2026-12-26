import 'package:flutter/material.dart';

import '../domain/field_type.dart';
import 'choice_input.dart';
import 'date_input.dart';
import 'field_input.dart';
import 'location_input.dart';
import 'photo_input.dart';
import 'textual_input.dart';
import 'yes_no_input.dart';

/// فهرست همه نوع فیلدها و ویجت ورودی هر کدوم.
/// نوع جدید = یه ویجت جدید + یه خط توی این جدول.
final Map<FieldType, FieldInputBuilder> fieldInputBuilders = {
  FieldType.text: buildTextInput,
  FieldType.code: buildCodeInput,
  FieldType.integer: buildIntegerInput,
  FieldType.decimal: buildDecimalInput,
  FieldType.singleChoice: buildSingleChoiceInput,
  FieldType.multiChoice: buildMultiChoiceInput,
  FieldType.yesNo: buildYesNoInput,
  FieldType.date: buildDateInput,
  FieldType.location: buildLocationInput,
  FieldType.photo: buildPhotoInput,
};

Widget buildFieldInput(FieldInputArgs args) {
  final builder = fieldInputBuilders[args.field.type];
  if (builder == null) {
    return Text('نوع فیلد «${args.field.type.label}» هنوز پشتیبانی نمی‌شه.');
  }
  return builder(args);
}
