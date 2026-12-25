import 'dart:math';
import 'package:flutter/material.dart';
import '../domain/models.dart';

typedef V = (double, double, double);

class Camera {
  double yaw = .6, pitch = .65, dist = 9;

  V _view(V p) {
    final (x, py, z) = p;
    final y = py - .6;
    final x1 = x * cos(yaw) - z * sin(yaw), z1 = x * sin(yaw) + z * cos(yaw);
    return (x1, y * cos(pitch) - z1 * sin(pitch), y * sin(pitch) + z1 * cos(pitch));
  }

  double depth(V p) => dist - _view(p).$3;
  double _f(Size s) => min(s.width, s.height * 1.3) * 1.25;

  Offset project(V p, Size s) {
    final v = _view(p), k = _f(s) / max(.1, depth(p));
    return s.center(Offset.zero) + Offset(v.$1 * k, -v.$2 * k);
  }

  V _world(V v) {
    final (x, y, z) = v;
    final y1 = y * cos(pitch) + z * sin(pitch), z1 = -y * sin(pitch) + z * cos(pitch);
    return (x * cos(yaw) + z1 * sin(yaw), y1 + .6, -x * sin(yaw) + z1 * cos(yaw));
  }

  V get position => _world((0, 0, dist));

  Offset? floorPoint(Offset o, Size s) {
    final d = (o - s.center(Offset.zero)) / _f(s);
    final a = position, b = _world((d.dx, -d.dy, dist - 1));
    final dy = b.$2 - a.$2;
    if (dy >= 0) return null;
    final t = -a.$2 / dy;
    return Offset(a.$1 + (b.$1 - a.$1) * t, a.$3 + (b.$3 - a.$3) * t);
  }
}

class Face {
  Face(this.path, this.color, [this.id]);
  final Path path;
  final Color color;
  final String? id;
}

Color _shade(int c, double k) => Color.lerp(Colors.black, Color(c), k)!;

/// Грани в порядке отрисовки; этот же список служит для выбора кликом.
List<Face> buildScene(Room room, Camera cam, Size size) {
  Path poly(List<V> p) => Path()..addPolygon([for (final v in p) cam.project(v, size)], true);
  final w = room.width / 2, d = room.depth / 2, eye = cam.position;
  const h = 2.6;
  final faces = <Face>[];
  // пол из досок
  final n = (room.width / .25).ceil();
  for (var i = 0; i < n; i++) {
    final a = -w + i * room.width / n, b = a + room.width / n;
    final joint = -d + room.depth * ((i * 7 % 10) + 1) / 12;
    for (final (z0, z1, k) in [(-d, joint, .92 + i % 3 * .03), (joint, d, 1 - i % 4 * .025)]) {
      faces.add(Face(poly([(a, 0, z0), (b, 0, z0), (b, 0, z1), (a, 0, z1)]), _shade(room.floor, k)));
    }
  }
  // только дальние от камеры стены; потолок сверху не виден
  void wall(V a, V b, double k) => faces.add(
      Face(poly([a, b, (b.$1, h, b.$3), (a.$1, h, a.$3)]), _shade(room.wall, k)));
  if (eye.$1 > -w) wall((-w, 0, -d), (-w, 0, d), .93);
  if (eye.$1 < w) wall((w, 0, -d), (w, 0, d), .93);
  if (eye.$3 < d) wall((-w, 0, d), (w, 0, d), .98);
  if (eye.$3 > -d) {
    wall((-w, 0, -d), (w, 0, -d), 1);
    void window(double x0, double x1, double y0, double y1, Color c) => faces.add(
        Face(poly([(x0, y0, -d), (x1, y0, -d), (x1, y1, -d), (x0, y1, -d)]), c));
    window(-.9, .9, .85, 2.15, Colors.white);
    window(-.83, -.03, .92, 2.08, const Color(0xFFBFE3FF));
    window(.03, .83, .92, 2.08, const Color(0xFFBFE3FF));
    faces.add(Face(poly([(-.8, 0, -d + .3), (.8, 0, -d + .3), (1.4, 0, -d + 1.9), (-.2, 0, -d + 1.9)]),
        const Color(0x40FFF3C4)));
  }

  final items = [...room.items]..sort((a, b) {
      if ((a.type == 'rug') != (b.type == 'rug')) return a.type == 'rug' ? -1 : 1;
      return cam.depth((b.x, .4, b.z)).compareTo(cam.depth((a.x, .4, a.z)));
    });
  for (final it in items) {
    final c = cos(it.angle), s = sin(it.angle);
    V at(double x, double y, double z) =>
        (it.x + (x * c + z * s) * it.scale, y * it.scale, it.z + (-x * s + z * c) * it.scale);
    final p = catalog[it.type]!;
    if (it.type != 'rug') {
      V sh(double x, double z) { final q = at(x, 0, z); return (q.$1 + .12, 0, q.$3 + .12); }
      faces.add(Face(poly([sh(-p.w / 2, -p.d / 2), sh(p.w / 2, -p.d / 2), sh(p.w / 2, p.d / 2), sh(-p.w / 2, p.d / 2)]),
          const Color(0x30000000)));
    }
    // нижние блоки раньше верхних, затем дальние раньше ближних
    final boxes = [...p.boxes]..sort((a, b) {
        if (a.y + a.h <= b.y) return -1;
        if (b.y + b.h <= a.y) return 1;
        return cam.depth(at(b.x, b.y, b.z)).compareTo(cam.depth(at(a.x, a.y, a.z)));
      });
    for (final b in boxes) {
      final x0 = b.x - b.w / 2, x1 = b.x + b.w / 2, z0 = b.z - b.d / 2, z1 = b.z + b.d / 2;
      final y0 = b.y, y1 = b.y + b.h;
      void face(List<V> q, V normal, double k) {
        final o = q.first;
        final dot = (eye.$1 - o.$1) * normal.$1 + (eye.$2 - o.$2) * normal.$2 + (eye.$3 - o.$3) * normal.$3;
        if (dot > 0) faces.add(Face(poly(q), _shade(b.color, k), it.id));
      }
      face([at(x0, y1, z0), at(x1, y1, z0), at(x1, y1, z1), at(x0, y1, z1)], (0, 1, 0), 1);
      face([at(x0, y0, z1), at(x1, y0, z1), at(x1, y1, z1), at(x0, y1, z1)], (s, 0, c), .88);
      face([at(x0, y0, z0), at(x1, y0, z0), at(x1, y1, z0), at(x0, y1, z0)], (-s, 0, -c), .72);
      face([at(x1, y0, z0), at(x1, y0, z1), at(x1, y1, z1), at(x1, y1, z0)], (c, 0, -s), .8);
      face([at(x0, y0, z0), at(x0, y0, z1), at(x0, y1, z1), at(x0, y1, z0)], (-c, 0, s), .78);
    }
  }
  return faces;
}

class ScenePainter extends CustomPainter {
  ScenePainter(this.faces, this.selected);
  final List<Face> faces;
  final String? selected;
  @override
  void paint(Canvas canvas, Size size) {
    for (final f in faces) {
      canvas.drawPath(f.path, Paint()..color = f.color);
      if (f.id != null && f.id == selected) {
        canvas.drawPath(f.path, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF2563EB));
      }
    }
  }
  @override
  bool shouldRepaint(ScenePainter old) => true;
}
