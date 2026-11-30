import 'dart:ui';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:vuathau/vn_map.dart';

MapCamera cam(double lat, double lng, double z, [Size s = const Size(390, 640)]) =>
    MapCamera(crs: const Epsg3857(), center: LatLng(lat, lng), zoom: z, rotation: 0, nonRotatedSize: s);

void main() {
  const vn = VnConstraint();
  bool inside(MapCamera c) {
    final b = c.visibleBounds;
    return b.south > 5.9 && b.north < 24 && b.west > 101.5 && b.east < 117.9;
  }

  test('khung nhìn luôn nằm trong lãnh thổ', () {
    for (final s in [const Size(390, 640), const Size(360, 560), const Size(1200, 800), const Size(800, 360)]) {
      for (final (lat, lng, z) in [(16.0, 106.2, 3.0), (39.9, 116.4, 8.0), (13.7, 100.5, 10.0), (-30.0, 10.0, 2.0), (23.8, 101.7, 6.0)]) {
        expect(inside(vn.constrain(cam(lat, lng, z, s))), isTrue, reason: '$s $lat $lng $z');
      }
    }
  });

  test('trong nước thì giữ nguyên, kể cả Hoàng Sa, Trường Sa', () {
    for (final (lat, lng) in [(10.78, 106.7), (21.03, 105.85), (16.5, 112.0), (8.65, 111.92), (8.6, 104.72), (23.3, 105.3)]) {
      final c = vn.constrain(cam(lat, lng, 14));
      expect(c.zoom, 14);
      expect(c.center.latitude, closeTo(lat, 1e-9));
      expect(c.center.longitude, closeTo(lng, 1e-9));
    }
  });
}
