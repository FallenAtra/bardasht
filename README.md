# برداشت (Bardasht)

اپ اندرویدی آفلاین برای ساخت فرم برداشت میدانی و پر کردن سریع آن در محل، با خروجی سازگار با ArcGIS/QGIS.
ساخته‌شده با Flutter، فارسی و راست‌به‌چپ. حداقل اندروید ۸.

سند طراحی و نقشه راه: [docs/DESIGN.md](docs/DESIGN.md)

## وضعیت

مرحله **M0** (اسکلت): برنامه باز می‌شود، فونت فارسی (وزیرمتن) و راست‌به‌چپ کار می‌کند، و ساخت خودکار APK برقرار است.

## گرفتن APK

1. به تب **Actions** مخزن برو.
2. آخرین اجرای موفق **Build APK** را باز کن.
3. پایین صفحه از بخش **Artifacts** فایل `bardasht-apk` را دانلود کن و زیپ را باز کن.
4. برای اکثر گوشی‌های امروزی فایل `app-arm64-v8a-release.apk` را نصب کن. اگر گوشی قدیمی (۳۲ بیتی) است، `app-armeabi-v7a-release.apk`.

## اجرای محلی (اختیاری)

نیاز به نصب Flutter دارد. پوشه `android/` داخل مخزن نیست و با اسکریپت زیر ساخته می‌شود:

```bash
bash tool/setup_android.sh
flutter pub get
flutter test
flutter run
```

## مجوزها

فونت وزیرمتن تحت مجوز SIL OFL است ([assets/fonts/OFL.txt](assets/fonts/OFL.txt)).
