import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// عکس‌ها. توی برداشت فقط اسم فایل ذخیره می‌شه.
abstract class PhotoStore {
  /// عکس جدید از دوربین یا گالری. اسم فایل، یا null اگه کاربر بی‌خیال شد.
  Future<String?> add({required bool camera});

  /// محتوای عکس، یا null اگه فایلش نیست.
  Future<Uint8List?> read(String name);

  /// برای بازیابی بکاپ: عکس رو با همون اسم قبلی می‌ذاره سر جاش.
  Future<void> write(String name, Uint8List bytes);
}

class DevicePhotoStore implements PhotoStore {
  Future<Directory> _folder() async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory(p.join(docs.path, 'photos')).create(recursive: true);
  }

  @override
  Future<String?> add({required bool camera}) async {
    // عکس کوچیک می‌شه تا حافظه گوشی و حجم خروجی زیاد نشه.
    final picked = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (picked == null) return null;
    final name = 'IMG_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(p.join((await _folder()).path, name))
        .writeAsBytes(await picked.readAsBytes(), flush: true);
    return name;
  }

  @override
  Future<Uint8List?> read(String name) async {
    // اسم ممکنه از فایل بکاپ اومده باشه؛ نباید از پوشه عکس‌ها بیرون بره.
    if (p.basename(name) != name) return null;
    final file = File(p.join((await _folder()).path, name));
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> write(String name, Uint8List bytes) async {
    if (p.basename(name) != name) return;
    await File(p.join((await _folder()).path, name))
        .writeAsBytes(bytes, flush: true);
  }
}

/// توی تست‌ها عوض می‌شه.
PhotoStore photoStore = DevicePhotoStore();
