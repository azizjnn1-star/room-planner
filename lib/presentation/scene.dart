import 'dart:math';
import 'package:flutter/material.dart';
import '../domain/models.dart';

typedef V = (double, double, double);

class Camera {
  Camera({this.ty = .8, this.dist = 18});
  final double ty;
  double yaw = .75, pitch = .6, dist;

  void reset() { yaw = .75; pitch = .6; dist = 18; }

  V _view(V p) {
    final (x, py, z) = p;
    final y = py - ty;
    final x1 = x * cos(yaw) - z * sin(yaw), z1 = x * sin(yaw) + z * cos(yaw);
    return (x1, y * cos(pitch) - z1 * sin(pitch), y * sin(pitch) + z1 * cos(pitch));
  }

  double depth(V p) => dist - _view(p).$3;
  double _f(Size s) => min(s.width, s.height * 1.3) * 2.6;

  Offset project(V p, Size s) {
    final v = _view(p), k = _f(s) / max(.1, depth(p));
    return s.center(Offset.zero) + Offset(v.$1 * k, -v.$2 * k);
  }

  V _world(V v) {
    final (x, y, z) = v;
    final y1 = y * cos(pitch) + z * sin(pitch), z1 = -y * sin(pitch) + z * cos(pitch);
    return (x * cos(yaw) + z1 * sin(yaw), y1 + ty, -x * sin(yaw) + z1 * cos(yaw));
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
  Face(this.path, this.color, {this.id, this.blur = false, this.ring = false});
  final Path path;
  final Color color;
  final String? id;
  final bool blur, ring;
}

Color _shade(int c, double k) => Color.lerp(Colors.black, Color(c), k.clamp(0.0, 1.0))!;
Path _poly(Camera cam, Size size, List<V> p) =>
    Path()..addPolygon([for (final v in p) cam.project(v, size)], true);

List<Face> itemFaces(Item it, Camera cam, Size size, {double light = 1, double lift = 0}) {
  final c = cos(it.angle), s = sin(it.angle), eye = cam.position;
  V at(double x, double y, double z) =>
      (it.x + (x * c + z * s) * it.scale, y * it.scale + lift, it.z + (-x * s + z * c) * it.scale);
  final boxes = [...catalog[it.type]!.boxes]..sort((a, b) {
      if (a.y + a.h <= b.y + .001) return -1;
      if (b.y + b.h <= a.y + .001) return 1;
      return cam.depth(at(b.x, b.y, b.z)).compareTo(cam.depth(at(a.x, a.y, a.z)));
    });
  final faces = <Face>[];
  for (final b in boxes) {
    final round = b.sides == 0;
    final hw = b.w / 2, hd = b.d / 2, r = min(.09, min(hw, hd) * .7);
    final base = <(double, double)>[
      if (round)
        for (final (cx, cz, start) in [(-1, -1, 2), (1, -1, 3), (1, 1, 0), (-1, 1, 1)])
          for (var i = 0; i < 4; i++)
            (cx * (hw - r) + r * cos((start + i / 3) * pi / 2), cz * (hd - r) + r * sin((start + i / 3) * pi / 2))
      else if (b.sides == 4)
        for (final (x, z) in [(-1, -1), (1, -1), (1, 1), (-1, 1)]) (x * hw, z * hd)
      else
        for (var i = 0; i < b.sides; i++) (cos(i * 2 * pi / b.sides) * hw, sin(i * 2 * pi / b.sides) * hd)
    ];
    final bevel = round ? min(.045, b.h / 3) : 0.0;
    V low((double, double) p) => at(b.x + p.$1, b.y, b.z + p.$2);
    V high((double, double) p) => at(b.x + p.$1 * b.top, b.y + b.h - bevel, b.z + p.$2 * b.top);
    V cap((double, double) p) => at(b.x + p.$1 * b.top * (hw - bevel) / hw, b.y + b.h,
        b.z + p.$2 * b.top * (hd - bevel) / hd);
    void add(List<V> q, double k) => faces.add(Face(_poly(cam, size, q), _shade(b.color, k * light), id: it.id));
    final edges = <List<V>>[];
    for (var i = 0; i < base.length; i++) {
      final p = base[i], q = base[(i + 1) % base.length];
      var mx = q.$2 - p.$2, mz = p.$1 - q.$1;
      final len = max(.0001, sqrt(mx * mx + mz * mz));
      mx /= len;
      mz /= len;
      final nx = mx * c + mz * s, nz = -mx * s + mz * c, o = low(p);
      if ((eye.$1 - o.$1) * nx + (eye.$3 - o.$3) * nz > 0) {
        final k = .86 - .1 * nx + .06 * nz;
        add([low(p), low(q), high(q), high(p)], k);
        if (round) edges.add([high(p), high(q), cap(q), cap(p)]);
      }
    }
    for (final e in edges) {
      add(e, .95);
    }
    add([for (final p in base) round ? cap(p) : high(p)], 1);
  }
  return faces;
}

List<Face> buildScene(Room room, Camera cam, Size size, {bool night = false, String? selected, bool blocked = false, String? dropId, double lift = 0}) {
  final w = room.width / 2, d = room.depth / 2, eye = cam.position;
  final light = night ? .6 : 1.0;
  const h = 2.5, t = .12;
  final faces = <Face>[];
  void quad(List<V> p, Color c, {bool blur = false}) =>
      faces.add(Face(_poly(cam, size, p), c, blur: blur));
  void flat(double x0, double x1, double z0, double z1, Color c, {double y = 0, bool blur = false}) =>
      quad([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], c, blur: blur);

  flat(-w + .2, w + .3, -d + .2, d + .3, const Color(0x28000000), y: -.25, blur: true);
  // торцы плиты пола
  quad([(-w, 0, d), (w, 0, d), (w, -.16, d), (-w, -.16, d)], _shade(0xFFE2D6C6, light));
  quad([(w, 0, -d), (w, 0, d), (w, -.16, d), (w, -.16, -d)], _shade(0xFFCFC2B0, light));
  final n = (room.width / .25).ceil();
  for (var i = 0; i < n; i++) {
    final a = -w + i * room.width / n, b = a + room.width / n;
    final joint = -d + room.depth * ((i * 7 % 10) + 1) / 12;
    flat(a, b, -d, joint, _shade(room.floor, (.93 + i % 3 * .03) * light));
    flat(a, b, joint, d, _shade(room.floor, (1 - i % 4 * .02) * light));
  }
  final left = eye.$1 > -w, back = eye.$3 > -d;
  void wall(V a, V b, V out, double k) {
    V up(V p) => (p.$1, h, p.$3);
    V o(V p) => (p.$1 + out.$1, h, p.$3 + out.$3);
    quad([a, b, up(b), up(a)], _shade(room.wall, k * light));
    quad([up(a), up(b), o(b), o(a)], _shade(room.wall, .8 * light));
  }
  if (back) wall((-w, 0, -d), (w, 0, -d), (0, 0, -t), .97);
  if (eye.$1 < w) wall((w, 0, -d), (w, 0, d), (t, 0, 0), .9);
  if (eye.$3 < d) wall((-w, 0, d), (w, 0, d), (0, 0, t), .93);
  if (left) {
    wall((-w, 0, -d), (-w, 0, d), (-t, 0, 0), .9);
    void pane(double z0, double z1, double y0, double y1, Color c) =>
        quad([(-w, y0, z0), (-w, y0, z1), (-w, y1, z1), (-w, y1, z0)], c);
    pane(-1.2, 1.2, .5, 2.2, _shade(0xFFFFFFFF, light));
    for (var i = 0; i < 3; i++) {
      final z = -1.14 + i * .78;
      final glass = Color(night ? 0xFF26345C : 0xFFF2FAFF);
      pane(z, z + .72, .56, 1.66, glass);
      pane(z, z + .72, 1.72, 2.14, glass);
      if (!night) {
        // солнечные пятна от каждой створки
        for (final (x0, x1) in [(.25, 1.35), (1.45, 1.9)]) {
          quad([(-w + x0, 0, z + x0 * .35), (-w + x0, 0, z + .66 + x0 * .35),
              (-w + x1, 0, z + .66 + x1 * .35), (-w + x1, 0, z + x1 * .35)],
              const Color(0x45FFF6D8), blur: true);
        }
      }
    }
  }

  final items = [...room.items]..sort((a, b) {
      if ((a.type == 'rug') != (b.type == 'rug')) return a.type == 'rug' ? -1 : 1;
      return cam.depth((b.x, .4, b.z)).compareTo(cam.depth((a.x, .4, a.z)));
    });
  for (final it in items) {
    final p = catalog[it.type]!;
    final c = cos(it.angle), s = sin(it.angle);
    List<V> foot(double grow, double dx) => [
          for (final (i, j) in [(-1, -1), (1, -1), (1, 1), (-1, 1)])
            (it.x + dx + (i * c * (p.w / 2 + grow) + j * s * (p.d / 2 + grow)) * it.scale, 0.0,
             it.z + dx + (-i * s * (p.w / 2 + grow) + j * c * (p.d / 2 + grow)) * it.scale)
        ];
    if (it.type != 'rug') quad(foot(0, .14), const Color(0x38000000), blur: true);
    if (it.id == selected) {
      faces.add(Face(_poly(cam, size, foot(.1, 0)), Color(blocked ? 0x44E53935 : 0x332F3BE0), ring: true));
    }
    faces.addAll(itemFaces(it, cam, size, light: it.type == 'lamp' ? 1 : light, lift: it.id == dropId ? lift : 0));
  }
  return faces;
}

class ScenePainter extends CustomPainter {
  ScenePainter(this.faces);
  final List<Face> faces;
  @override
  void paint(Canvas canvas, Size size) {
    for (final f in faces) {
      canvas.drawPath(f.path, Paint()
        ..color = f.color
        ..maskFilter = f.blur ? const MaskFilter.blur(BlurStyle.normal, 4) : null);
      if (f.ring) {
        canvas.drawPath(f.path, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = f.color.withAlpha(255));
      }
    }
  }
  @override
  bool shouldRepaint(ScenePainter old) => true;
}
