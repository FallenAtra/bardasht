/// یه نقطه GPS. توی برداشت به شکل متن «عرض,طول,دقت» ذخیره می‌شه.
class GeoPoint {
  const GeoPoint(this.lat, this.lon, [this.accuracy]);

  final double lat;
  final double lon;

  /// دقت تقریبی به متر.
  final double? accuracy;

  String encode() => [
        lat.toStringAsFixed(7),
        lon.toStringAsFixed(7),
        if (accuracy != null) accuracy!.toStringAsFixed(1),
      ].join(',');

  static GeoPoint? tryParse(String text) {
    final parts = text.split(',');
    if (parts.length < 2 || parts.length > 3) return null;
    final numbers = parts.map(double.tryParse).toList();
    if (numbers.any((n) => n == null || !n.isFinite)) return null;
    final lat = numbers[0]!;
    final lon = numbers[1]!;
    if (lat.abs() > 90 || lon.abs() > 180) return null;
    return GeoPoint(lat, lon, numbers.length == 3 ? numbers[2] : null);
  }
}
