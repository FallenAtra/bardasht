import '../domain/form_template.dart';
import '../domain/project.dart';
import '../domain/record_data.dart';
import '../domain/value_list.dart';
import '../presets/default_templates.dart';
import '../presets/default_value_lists.dart';

/// واسط ذخیره‌سازی. برنامه از نسخه SQLite استفاده می‌کنه و تست‌ها از نسخه حافظه‌ای.
abstract class TemplateRepository {
  Future<List<FormTemplate>> listTemplates();
  Future<FormTemplate?> getTemplate(String id);
  Future<void> saveTemplate(FormTemplate template);
  Future<void> deleteTemplate(String id);

  Future<List<ValueList>> listValueLists();
  Future<void> saveValueList(ValueList list);

  Future<List<Project>> listProjects();
  Future<void> saveProject(Project project);
  Future<void> deleteProject(String id);

  /// همه برداشت‌های یه قالب، یا اگه [projectId] داده بشه فقط مال اون پروژه.
  Future<List<RecordData>> listRecords(String templateId, {String? projectId});
  Future<RecordData?> getRecord(int id);

  /// ذخیره (جدید یا ویرایش). رکورد ذخیره‌شده، با شناسه، برمی‌گرده.
  Future<RecordData> saveRecord(RecordData record);
  Future<void> deleteRecord(int id);
  Future<int> countRecords(String templateId);

  /// برداشت‌های بدون پروژه (از نسخه‌های قبل) رو پاک می‌کنه؛ خروجی: تعدادشون.
  Future<int> deleteLooseRecords();

  Future<String?> getMeta(String key);
  Future<void> setMeta(String key, String value);
}

const String _seedKey = 'seed_version';
const String _seedVersion = '2';

/// قالب‌ها و فهرست‌های پیش‌فرض رو می‌ریزه. فقط وقتی اجرا می‌شه که نسخه الگوها عوض شده باشه
/// (یا بار اول باشه)، پس اگه کاربر چیزی رو پاک کرد دوباره برنمی‌گرده.
Future<void> seedDefaultsIfNeeded(TemplateRepository repo) async {
  if (await repo.getMeta(_seedKey) == _seedVersion) return;
  final existing = {for (final l in await repo.listValueLists()) l.id};
  for (final list in defaultValueLists()) {
    if (existing.contains(list.id)) continue;
    await repo.saveValueList(list);
  }
  for (final template in defaultTemplates()) {
    // قالبی که کاربر ممکنه ویرایشش کرده باشه بازنویسی نمی‌شه.
    if (await repo.getTemplate(template.id) != null) continue;
    await repo.saveTemplate(template);
  }
  await repo.setMeta(_seedKey, _seedVersion);
}
