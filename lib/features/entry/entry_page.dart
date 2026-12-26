import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/template_repository.dart';
import '../../domain/field_def.dart';
import '../../domain/field_type.dart';
import '../../domain/floor_group.dart';
import '../../domain/form_template.dart';
import '../../domain/makan_suggestion.dart';
import '../../domain/project.dart';
import '../../domain/record_data.dart';
import '../../domain/record_validation.dart';
import '../../domain/value_list.dart';
import '../../field_types/field_input.dart';
import '../../field_types/registry.dart';
import '../theme/theme_page.dart';
import 'celebration.dart';
import 'floor_group.dart';

/// صفحه پر کردن فرم (برداشت جدید یا ویرایش). نتیجه true یعنی چیزی ذخیره شد.
class EntryPage extends StatefulWidget {
  const EntryPage({
    super.key,
    required this.repository,
    required this.template,
    required this.valueLists,
    this.record,
    this.project,
  });

  /// برداشت جدید توی این پروژه ثبت می‌شه و مقدارهای ثابتش خودکار پر می‌شن.
  final Project? project;

  final TemplateRepository repository;
  final FormTemplate template;
  final Map<String, ValueList> valueLists;

  /// اگه null نباشه یعنی داریم ویرایش می‌کنیم.
  final RecordData? record;

  @override
  State<EntryPage> createState() => _EntryPageState();
}

class _EntryPageState extends State<EntryPage> {
  final ScrollController _scroll = ScrollController();
  final Map<String, GlobalKey> _anchors = {};
  late Map<String, String?> _values;
  Map<String, String> _errors = {};

  /// با هر «ذخیره و بعدی» زیاد می‌شه تا ورودی‌ها از نو ساخته بشن.
  int _epoch = 0;
  bool _dirty = false;
  bool _saving = false;

  bool get _isEdit => widget.record != null;

  /// طبقه‌هایی که کاربر اضافه کرده (هنوز ممکنه خالی باشن).
  final Set<String> _openFloors = {};

  bool _isFloorOpen(FloorPair floor) =>
      _openFloors.contains(floor.suffix) ||
      [floor.use, floor.count].any((f) =>
          f.isRequired || _values[f.key] != null || _errors[f.key] != null);

  void _removeFloor(FloorPair floor) {
    _openFloors.remove(floor.suffix);
    _set(floor.use.key, null);
    _set(floor.count.key, null);
  }

  Widget _field(FieldDef f) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: KeyedSubtree(
          key: _anchor(f.key),
          child: KeyedSubtree(
            key: ValueKey(
              '${f.key}#$_epoch#${f.key == makanKey ? _makanEpoch : 0}',
            ),
            child: buildFieldInput(
              FieldInputArgs(
                field: f,
                value: _values[f.key],
                onChanged: (v) => _set(f.key, v),
                valueList: widget.valueLists[f.valueListId],
                errorText: _errors[f.key],
              ),
            ),
          ),
        ),
      );

  // فیلدهای ثابت پروژه موقع ثبت جدید نشون داده نمی‌شن.
  List<FieldDef> _visible(SectionDef section) => [
        for (final f in section.fields)
          if (_isEdit || widget.project?.fixedValues[f.key] == null) f,
      ];

  /// چند تا از فیلدهای روی صفحه پر شده. طبقه‌هایی که باز نشدن حساب نمی‌شن.
  FormProgress _progress() {
    var filled = 0;
    var total = 0;
    for (final section in widget.template.sections) {
      final fields = _visible(section);
      final closed = {
        for (final p in floorPairs(fields))
          if (!_isFloorOpen(p)) ...[p.use.key, p.count.key],
      };
      for (final f in fields) {
        if (closed.contains(f.key)) continue;
        // GPS و عکس اختیاری حساب می‌شن و روی نوار اثری ندارن.
        if (f.type == FieldType.location || f.type == FieldType.photo) continue;
        total++;
        if (_values[f.key]?.trim().isNotEmpty ?? false) filled++;
      }
    }
    return FormProgress(filled: filled, total: total);
  }

  List<Widget> _sectionBody(SectionDef section) {
    final fields = _visible(section);
    final floors = floorPairs(fields);
    final grouped = {
      for (final p in floors) ...[p.use.key, p.count.key],
    };
    return [
      for (final f in fields)
        if (!grouped.contains(f.key)) _field(f),
      if (floors.isNotEmpty)
        FloorGroup(
          floors: floors,
          isOpen: _isFloorOpen,
          buildField: _field,
          onAdd: (p) => setState(() => _openFloors.add(p.suffix)),
          onRemove: _removeFloor,
        ),
    ];
  }

  /// برداشت‌های قبلی، برای پیشنهاد شماره Makan.
  List<RecordData> _previous = [];
  bool _makanTouched = false;
  int _makanEpoch = 0;

  Future<void> _loadPrevious() async {
    final records = await widget.repository
        .listRecords(widget.template.id, projectId: widget.project?.id);
    if (!mounted) return;
    setState(() {
      _previous = records;
      _suggest();
    });
  }

  /// فقط برای برداشت جدید و تا وقتی کاربر خودش Makan رو دست نزده.
  void _suggest() {
    if (_isEdit || _makanTouched || !_values.containsKey(makanKey)) return;
    final next = suggestMakan(_previous, _values);
    if (next == null || next == _values[makanKey]) return;
    _values[makanKey] = next;
    _makanEpoch++;
  }

  @override
  void initState() {
    super.initState();
    _values = _initialValues();
    if (!_isEdit) _loadPrevious();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Map<String, String?> _initialValues({Map<String, String>? carry}) {
    final existing = widget.record?.values;
    final out = <String, String?>{};
    for (final f in widget.template.allFields) {
      if (existing != null) {
        out[f.key] = existing[f.key];
      } else if (widget.project?.fixedValues[f.key] != null) {
        out[f.key] = widget.project!.fixedValues[f.key];
      } else if (carry != null && f.carryOver && carry[f.key] != null) {
        out[f.key] = carry[f.key];
      } else {
        out[f.key] = f.defaultValue;
      }
    }
    return out;
  }

  GlobalKey _anchor(String key) => _anchors.putIfAbsent(key, () => GlobalKey());

  void _set(String key, String? value) {
    setState(() {
      _values[key] = value;
      _dirty = true;
      _errors = Map.of(_errors)..remove(key);
      if (key == makanKey) _makanTouched = true;
      if (parcelKeys.contains(key)) _suggest();
    });
  }

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _save({required bool next}) async {
    if (_saving) return;
    final errors = validateRecord(widget.template, _values, widget.valueLists);
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      _message('چند تا فیلد درست پر نشده.');
      final firstKey = widget.template.allFields
          .map((f) => f.key)
          .firstWhere(errors.containsKey);
      final ctx = _anchors[firstKey]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 300),
          alignment: 0.1,
        );
      }
      return;
    }

    setState(() => _saving = true);
    // از قبل می‌گیریم تا نشان «ثبت شد» بعد از بسته شدن صفحه هم دیده بشه.
    final overlay = Overlay.of(context, rootOverlay: true);
    final now = DateTime.now();
    final base = widget.record ??
        RecordData(
          templateId: widget.template.id,
          projectId: widget.project?.id,
          values: const {},
          createdAt: now,
          updatedAt: now,
        );
    try {
      final saved = await widget.repository
          .saveRecord(base.copyWith(values: {
        // مقدار فیلدهایی که از قالب حذف شدن هم نگه داشته می‌شه.
        for (final e in base.values.entries)
          if (!_values.containsKey(e.key)) e.key: e.value,
        ...cleanValues(_values),
      }));
      // ویرایش برداشت قبلی جزو شمارش جمله ۳۰تایی نیست.
      final total = _isEdit
          ? 0
          : await widget.repository.countRecords(widget.template.id);
      if (!mounted) return;
      showSavedMark(overlay, total: total);
      if (next) {
        setState(() {
          _previous = [..._previous, saved];
          _values = _initialValues(carry: saved.values);
          _makanTouched = false;
          _openFloors.clear();
          _suggest();
          _errors = {};
          _epoch++;
          _dirty = false;
          _saving = false;
        });
        if (_scroll.hasClients) {
          _scroll.animateTo(
            0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      } else {
        _dirty = false;
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _message('ذخیره نشد. دوباره امتحان کن.');
    }
  }

  Future<bool> _confirmDiscard() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تغییراتت ذخیره نشده'),
        content: const Text('اگه الان بری بیرون، چیزایی که نوشتی از بین می‌ره. مطمئنی؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('نه، می‌مونم'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('آره، برو بیرون'),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final leave = await _confirmDiscard();
        if (leave && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEdit ? 'ویرایش برداشت' : 'برداشت جدید'),
          bottom: _progress(),
          actions: [
            ValueListenableBuilder<ThemeSettings>(
              valueListenable: themeSettings,
              builder: (context, settings, _) => IconButton(
                key: const ValueKey('sun_toggle'),
                tooltip: 'حالت آفتاب',
                icon: Icon(
                    settings.sun ? Icons.wb_sunny : Icons.wb_sunny_outlined),
                onPressed: () => saveTheme(
                    widget.repository, settings.copyWith(sun: !settings.sun)),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final section in widget.template.sections) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 12),
                  child: Text(section.title, style: theme.textTheme.titleMedium),
                ),
                ..._sectionBody(section),
              ],
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('save_button'),
                    onPressed: _saving ? null : () => _save(next: false),
                    child: Text(_isEdit ? 'ذخیره تغییرات' : 'ذخیره'),
                  ),
                ),
                if (!_isEdit) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('save_next_button'),
                      onPressed: _saving ? null : () => _save(next: true),
                      child: const Text('ذخیره و بعدی'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
