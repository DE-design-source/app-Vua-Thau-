// Bản đồ chỉ trong lãnh thổ Việt Nam (góp ý 30/11/2026), gồm Hoàng Sa, Trường Sa: kéo / thu nhỏ không ra ngoài được.
// Cùng khung với web (frontend/src/utils/vnBounds.js).
import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

const _south = 6.0, _west = 101.6, _north = 23.9, _east = 117.8;

/// Giữ khung nhìn nằm gọn trong lãnh thổ. Khác CameraConstraint.contain: thu nhỏ quá thì kéo về mức vừa khít
/// (contain trả null: bản đồ đứng hình khi đổi cỡ màn hình).
class VnConstraint extends CameraConstraint {
  const VnConstraint();

  @override
  MapCamera constrain(MapCamera camera) {
    final s = camera.size;
    if (!s.width.isFinite || !s.height.isFinite || s.width <= 0 || s.height <= 0) return camera; // chưa biết cỡ bản đồ
    Rect box(double z) {
      final a = camera.projectAtZoom(const LatLng(_north, _west), z), b = camera.projectAtZoom(const LatLng(_south, _east), z);
      return Rect.fromLTRB(a.dx, a.dy, b.dx, b.dy);
    }

    var z = camera.zoom;
    final b0 = box(z);
    final k = math.max(s.width / b0.width, s.height / b0.height);
    if (k > 1) z += math.log(k) / math.ln2 + 1e-6;
    final b = box(z);
    final c = camera.projectAtZoom(camera.center, z);
    final hw = s.width / 2, hh = s.height / 2;
    final p = Offset(
      c.dx.clamp(b.left + hw, math.max(b.left + hw, b.right - hw)).toDouble(),
      c.dy.clamp(b.top + hh, math.max(b.top + hh, b.bottom - hh)).toDouble(),
    );
    if (p == c && z == camera.zoom) return camera;
    return camera.withPosition(center: camera.unprojectAtZoom(p, z), zoom: z);
  }
}

/// Hoàng Sa, Trường Sa: nền bản đồ chỉ ghi "Biển Đông", 2 quần đảo không có tên (góp ý 01/12/2026) -> tự thêm 1 lớp nhãn.
/// Cùng vị trí và chữ với web (frontend/src/utils/vnBounds.js, VN_ISLAND_LABELS).
const vnIslandLabels = [
  (LatLng(16.45, 112.1), 'QĐ. Hoàng Sa\n(Việt Nam)'),
  (LatLng(9.9, 114.3), 'QĐ. Trường Sa\n(Việt Nam)'),
];

/// Lớp nhãn 2 quần đảo, đặt ngay sau lớp nền trong FlutterMap(children: [...]).
class VnIslandLabels extends StatelessWidget {
  const VnIslandLabels({super.key});

  @override
  Widget build(BuildContext context) => MarkerLayer(markers: [
        for (final (p, t) in vnIslandLabels)
          Marker(
            point: p,
            width: 130,
            height: 34,
            child: IgnorePointer(
              child: Text(
                t,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.25,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF3F6E93),
                  shadows: [Shadow(color: Color(0xFFFFFFFF), blurRadius: 3)],
                ),
              ),
            ),
          ),
      ]);
}
