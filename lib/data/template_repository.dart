import '../domain/form_template.dart';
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

  Future<String?> getMeta(String key);
  Future<void> setMeta(String key, String value);
}

const String _seedKey = 'seed_version';
const String _seedVersion = '1';

/// بار اول قالب‌ها و فهرست‌های پیش‌فرض رو می‌ریزه. بعدش دیگه دست نمی‌زنه،
/// پس اگه کاربر چیزی رو پاک کرد دوباره برنمی‌گرده.
Future<void> seedDefaultsIfNeeded(TemplateRepository repo) async {
  if (await repo.getMeta(_seedKey) == _seedVersion) return;
  for (final list in defaultValueLists()) {
    await repo.saveValueList(list);
  }
  for (final template in defaultTemplates()) {
    await repo.saveTemplate(template);
  }
  await repo.setMeta(_seedKey, _seedVersion);
}
