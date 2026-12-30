<div dir="rtl">

<p align="center"><img src="docs/icon.png" width="120" alt="آیکون برداشت"></p>

# برداشت (Bardasht)

برنامه‌ی اندرویدی برای برداشت میدانی: فرم خودت رو بساز، توی محل بدون اینترنت سریع پرش کن و خروجیش رو ببر توی ArcGIS یا QGIS.

## امکانات

- **فرم دلخواه:** قالب آماده‌ی کاربری و ساختمان، به‌علاوه‌ی ساخت و ویرایش بخش‌ها، فیلدها و فهرست کدها.
- **برداشت سریع:** پروژه با مقدارهای ثابت، «ذخیره و بعدی»، پیشنهاد `Makan` و نوار پیشرفت فرم.
- **GPS و عکس:** بدون نیاز به اینترنت.
- **خروجی:** CSV همراه `schema.ini` برای ArcMap (اگه عکس داشته باشی، zip).
- **بکاپ و بازیابی:** همه‌ی داده‌ها و عکس‌ها توی یه فایل.
- **ظاهر:** چند تم، رنگ دلخواه و «حالت آفتاب» برای زیر آفتاب تند.
- **کاربری پازلی:** یه بازی کوچیک برای وقتی حوصلت سر رفت، با ۵ آرنا، آهنگ و دستاورد. لیدربوردش اختیاریه و تنها بخشیه که اینترنت می‌خواد؛ اگه عضو شی فقط اسم مستعار و امتیاز کلت فرستاده می‌شه (کد سرور توی `server/`).

## تصاویر

<p align="center">
<img src="docs/screenshots/home.jpg" width="200" alt="صفحه خانه">
<img src="docs/screenshots/records.jpg" width="200" alt="لیست برداشت‌ها">
<img src="docs/screenshots/themes.jpg" width="200" alt="تم‌ها">
<img src="docs/screenshots/game.jpg" width="200" alt="کاربری پازلی">
</p>

## نصب

اندروید ۸ یا بالاتر.

1. از بخش [Releases](https://github.com/FallenAtra/bardasht/releases) فایل APK رو دانلود کن. برای بیشتر گوشی‌ها `arm64-v8a` و برای گوشی‌های قدیمی ۳۲ بیتی `armeabi-v7a`.
2. فایل رو باز کن و اگه گوشی پرسید، اجازه‌ی نصب از اون منبع رو بده.

قبل از حذف برنامه حتماً بکاپ بگیر؛ با حذفش داده‌ها هم پاک می‌شن.

## خروجی توی ArcMap

1. دو فایل CSV و `schema.ini` رو توی یه پوشه بذار (اگه zip گرفتی، اول Extract کن).
2. با Add Data فایل CSV رو اضافه کن.
3. برای نقطه‌های GPS روی جدول Display XY Data بزن: X ستون `_X`، Y ستون `_Y` و سیستم مختصات WGS 1984.

مراحل کامل‌تر توی «راهنما»ی خود برنامه هست.

## ساخت از روی کد

با Flutter. پوشه‌ی `android/` توی مخزن نیست و با اسکریپت ساخته می‌شه:

```bash
bash tool/setup_android.sh
flutter pub get
flutter test
flutter run
```

سند طراحی: [docs/DESIGN.md](docs/DESIGN.md)

## سازنده

FallenAtra (AmiraliTyb)

## مجوز

کد برنامه با مجوز [GPL-3.0](LICENSE) منتشر شده: استفاده و تغییرش آزاده، ولی نسخه‌ی تغییریافته‌ای که پخش بشه هم باید با همین مجوز و متن‌باز باشه.

<div dir="ltr">

Copyright (C) 2026 FallenAtra (AmiraliTyb). Additional permission under GNU GPL version 3 section 7: you may link or combine this program with Google Play services libraries and convey the resulting work.

</div>

فونت وزیرمتن مجوز جدا دارد: [SIL OFL](assets/fonts/OFL.txt).

</div>
