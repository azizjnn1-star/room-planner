import 'models.dart';

// (тип, x, z, угол) для комнаты 5×4
const _presets = <(String, int, List<(String, double, double, double)>)>[
  ('Пустая', 0xFFF1EBE1, []),
  ('Гостиная', 0xFFD5C3A5, [('rug', .2, -.4, 0), ('sofa', .2, -1.5, 0), ('table', .2, -.3, 0),
    ('tv', .2, 1.7, 3.1416), ('plant', -1.9, -1.6, 0), ('lamp', 2, -1.6, 0)]),
  ('Спальня', 0xFF8FA5C4, [('rug', 0, .3, 0), ('bed', 0, -1, 0), ('wardrobe', 2.2, .6, 4.7124),
    ('lamp', -1.2, -1.7, 0), ('plant', -2, 1.4, 0)]),
  ('Кабинет', 0xFF9DAE88, [('rug', 0, .2, 0), ('shelf', -1.2, -1.8, 0), ('shelf', -.2, -1.8, 0),
    ('table', .2, .2, 0), ('armchair', 1.3, .2, 4.7124), ('lamp', 2, -1.5, 0), ('plant', -2, 1.4, 0)]),
];

final roomTypes = [for (final p in _presets) p.$1];

Room presetRoom(int type, double w, double d) {
  final (name, wall, list) = _presets[type];
  return Room(name: type == 0 ? 'Комната' : name, width: w, depth: d, wall: wall, items: [
    for (final (i, (t, x, z, a)) in list.indexed) Item('$name$i', t, x * w / 5, z * d / 4, a)
  ]);
}
