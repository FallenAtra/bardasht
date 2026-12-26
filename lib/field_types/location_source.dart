import 'package:geolocator/geolocator.dart';

import '../domain/geo_point.dart';

/// خطایی که پیامش مستقیم به کاربر نشون داده می‌شه.
class LocationFailure implements Exception {
  const LocationFailure(this.message);

  final String message;
}

typedef LocationSource = Future<GeoPoint> Function();

Future<GeoPoint> _fromGps() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const LocationFailure('GPS گوشی خاموشه. روشنش کن و دوباره بزن.');
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw const LocationFailure(
        'اجازه موقعیت داده نشده. از تنظیمات گوشی به برداشت اجازه بده.');
  }
  try {
    final p = await Geolocator.getCurrentPosition(
      // مستقیم از GPS گوشی، بدون نیاز به اینترنت و سرویس‌های گوگل.
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.best,
        forceLocationManager: true,
        timeLimit: const Duration(seconds: 60),
      ),
    );
    return GeoPoint(p.latitude, p.longitude, p.accuracy);
  } catch (_) {
    throw const LocationFailure(
        'موقعیت پیدا نشد. برو یه جای بازتر و دوباره امتحان کن.');
  }
}

/// توی تست‌ها عوض می‌شه.
LocationSource readLocation = _fromGps;
