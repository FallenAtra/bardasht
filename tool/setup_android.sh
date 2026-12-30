#!/usr/bin/env bash
# ساخت پوشه android از قالب Flutter و اعمال تنظیمات پروژه.
set -euo pipefail

MIN_SDK=26          # اندروید 8.0
APP_LABEL="برداشت"

rm -rf android
SCAFFOLD="$(mktemp -d)"
flutter create --platforms=android --org ir.bardasht --project-name bardasht "$SCAFFOLD/bardasht"
cp -r "$SCAFFOLD/bardasht/android" ./android

# حداقل نسخه اندروید (هر دو قالب kts و groovy)
sed -i "s/minSdk = flutter.minSdkVersion/minSdk = ${MIN_SDK}/" android/app/build.gradle* || true
sed -i "s/minSdkVersion flutter.minSdkVersion/minSdkVersion ${MIN_SDK}/" android/app/build.gradle* || true
if ! grep -Eq "minSdk(Version)?( =)? ${MIN_SDK}" android/app/build.gradle*; then
  echo "خطا: minSdk تنظیم نشد. محتوای فایل gradle:" >&2
  cat android/app/build.gradle* >&2
  exit 1
fi

# نام برنامه روی گوشی
sed -i "s/android:label=\"[^\"]*\"/android:label=\"${APP_LABEL}\"/" android/app/src/main/AndroidManifest.xml
grep -q "android:label=\"${APP_LABEL}\"" android/app/src/main/AndroidManifest.xml

# اجازه موقعیت (GPS)
MANIFEST=android/app/src/main/AndroidManifest.xml
sed -i 's|<application|<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>\n    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>\n    <application|' "$MANIFEST"
grep -q "ACCESS_FINE_LOCATION" "$MANIFEST"

# اینترنت فقط برای لیدربورد بازی (نسخه release خودش نداره)
sed -i 's|<application|<uses-permission android:name="android.permission.INTERNET"/>\n    <application|' "$MANIFEST"
grep -q "android.permission.INTERNET" "$MANIFEST"

# ابزار lint روی کد پلاگین عکس با Java 17 کرش می‌کنه (باگ خود lint)، پس توی build خاموشه.
cat >> android/app/build.gradle.kts <<'GRADLE'

android {
    lint {
        checkReleaseBuilds = false
    }
}
GRADLE

# آیکون اختصاصی (اندروید ۸ به بالا)
cp -r tool/android_res/. android/app/src/main/res/

# امضای ثابت: فقط وقتی کلید در دسترسه (GitHub Secrets). وگرنه همون کلید debug.
if [ -n "${BARDASHT_KEYSTORE:-}" ]; then
  if [ ! -f android/app/build.gradle.kts ]; then
    echo "خطا: build.gradle.kts پیدا نشد؛ امضا تنظیم نشد." >&2
    exit 1
  fi
  cat >> android/app/build.gradle.kts <<'GRADLE'

android {
    signingConfigs {
        create("stable") {
            storeFile = file(System.getenv("BARDASHT_KEYSTORE"))
            storeType = "pkcs12"
            storePassword = System.getenv("BARDASHT_KEYSTORE_PASSWORD")
            keyAlias = "bardasht"
            keyPassword = System.getenv("BARDASHT_KEYSTORE_PASSWORD")
        }
    }
    buildTypes {
        getByName("release") {
            signingConfig = signingConfigs.getByName("stable")
        }
    }
}
GRADLE
  echo "امضا با کلید ثابت تنظیم شد."
fi

echo "android/ آماده شد (minSdk=${MIN_SDK})."
