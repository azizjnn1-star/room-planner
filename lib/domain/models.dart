class Box {
  const Box(this.x, this.y, this.z, this.w, this.h, this.d, this.color, [this.sides = 4, this.top = 1.0]);
  final double x, y, z, w, h, d, top;
  final int color, sides;
}

class Product {
  const Product(this.name, this.category, this.w, this.d, this.h, this.boxes);
  final String name, category;
  final double w, d, h;
  final List<Box> boxes;
}

const _wood = 0xFFC0804C, _dark = 0xFF3A3330, _cream = 0xFFF1E9DC, _leaf = 0xFF5C8A4E;

// sides == 0: блок со скруглёнными углами и мягкой кромкой
List<Box> _seat(double w, int c, int seats) {
  final inner = w - .44, cw = inner / seats;
  return [
    for (final x in [-w / 2 + .12, w / 2 - .12])
      for (final z in [-.34, .34]) Box(x, 0, z, .07, .14, .07, _dark, 8, 1.4),
    Box(0, .13, 0, w, .24, .9, c, 0),
    Box(0, .37, -.33, w - .4, .5, .22, c, 0),
    Box(-w / 2 + .11, .37, 0, .22, .28, .9, c, 0),
    Box(w / 2 - .11, .37, 0, .22, .28, .9, c, 0),
    for (var i = 0; i < seats; i++)
      Box(-inner / 2 + cw * (i + .5), .37, .11, cw - .02, .14, .67, c, 0),
  ];
}

final catalog = <String, Product>{
  'sofa': Product('Диван', 'Мебель', 2, .9, .9, [..._seat(2, _cream, 2),
    const Box(-.55, .5, -.14, .4, .34, .14, 0xFFC8553D, 0), const Box(.55, .5, -.14, .4, .34, .14, 0xFF3F5C99, 0)]),
  'armchair': Product('Кресло', 'Мебель', .9, .9, .9, _seat(.9, 0xFFC8553D, 1)),
  'table': const Product('Столик', 'Мебель', .9, .9, .7, [Box(0, 0, 0, .45, .42, .45, _dark, 12),
    Box(0, .42, 0, .9, .07, .9, _wood, 18), Box(.12, .49, .08, .14, .22, .14, _cream, 10, .5)]),
  'bed': const Product('Кровать', 'Мебель', 1.6, 2, 1, [Box(0, 0, 0, 1.6, .3, 2, _wood),
    Box(0, .3, .03, 1.52, .18, 1.9, _cream, 0), Box(0, .3, -.95, 1.6, .65, .1, _wood),
    Box(0, .48, -.65, 1.1, .12, .36, 0xFFFFFFFF, 0), Box(0, .48, .4, 1.54, .04, 1.1, 0xFF7C93BD, 0)]),
  'wardrobe': const Product('Шкаф', 'Мебель', 1.2, .6, 2.1, [Box(0, 0, 0, 1.2, 2.1, .56, _wood),
    Box(-.3, .06, .29, .57, 1.98, .02, 0xFFCF935F), Box(.3, .06, .29, .57, 1.98, .02, 0xFFCF935F),
    Box(-.06, .95, .31, .03, .3, .03, _dark), Box(.06, .95, .31, .03, .3, .03, _dark)]),
  'shelf': const Product('Стеллаж', 'Мебель', .9, .35, 1.8, [Box(0, 0, -.15, .9, 1.8, .05, _wood),
    Box(-.43, 0, 0, .05, 1.8, .35, _wood), Box(.43, 0, 0, .05, 1.8, .35, _wood),
    Box(0, .5, 0, .82, .05, .33, _wood), Box(0, 1.1, 0, .82, .05, .33, _wood), Box(0, 1.75, 0, .82, .05, .35, _wood),
    Box(-.22, .55, 0, .26, .34, .22, 0xFFC8553D), Box(.2, 1.15, 0, .3, .3, .22, 0xFF3F5C99)]),
  'tv': const Product('Телевизор', 'Техника', 1.5, .42, 1.3, [Box(0, .08, 0, 1.5, .38, .42, _wood, 0),
    Box(0, 0, 0, 1.3, .08, .3, _dark), Box(0, .46, 0, .3, .08, .12, _dark),
    Box(0, .54, 0, 1.24, .72, .05, _dark), Box(0, .58, .032, 1.16, .64, .01, 0xFF4B5590)]),
  'fridge': const Product('Холодильник', 'Техника', .7, .7, 1.85, [Box(0, 0, 0, .7, 1.85, .66, 0xFFE4E8EC, 0),
    Box(.24, 1.0, .35, .04, .55, .03, _dark)]),
  'lamp': const Product('Торшер', 'Декор', .45, .45, 1.7, [Box(0, 0, 0, .36, .04, .36, _dark, 14),
    Box(0, .04, 0, .04, 1.35, .04, _dark, 8), Box(0, 1.35, 0, .45, .34, .45, 0xFFF2C77C, 16, .65)]),
  'plant': const Product('Фикус', 'Декор', .7, .7, 1.5, [Box(0, 0, 0, .28, .36, .28, _cream, 14, 1.25),
    Box(0, .36, 0, .05, .5, .05, _dark, 6), Box(-.17, .65, 0, .38, .2, .3, _leaf, 7, .4),
    Box(.17, .78, .05, .36, .22, .32, 0xFF6FA05C, 7, .4), Box(0, .95, -.08, .46, .24, .4, _leaf, 7, .4),
    Box(.04, 1.19, .03, .34, .3, .34, 0xFF6FA05C, 7, .2)]),
  'rug': const Product('Ковёр', 'Декор', 2, 1.5, .1, [Box(0, 0, 0, 2, .012, 1.5, 0xFFF3E6CC, 0),
    Box(0, .012, 0, 1.75, .004, 1.25, 0xFFFAF2E2, 0)]),
};

class Item {
  const Item(this.id, this.type, this.x, this.z, [this.angle = 0, this.scale = 1]);
  final String id, type;
  final double x, z, angle, scale;
  Item copyWith({String? id, double? x, double? z, double? angle, double? scale}) =>
      Item(id ?? this.id, type, x ?? this.x, z ?? this.z, angle ?? this.angle, scale ?? this.scale);
  Map<String, dynamic> toJson() => {'id': id, 'type': type, 'x': x, 'z': z, 'a': angle, 's': scale};
  factory Item.fromJson(Map<String, dynamic> j) => Item(j['id'], j['type'],
      (j['x'] as num).toDouble(), (j['z'] as num).toDouble(),
      (j['a'] as num).toDouble(), (j['s'] as num).toDouble());
}

class Room {
  const Room({this.name = 'Комната', this.width = 5, this.depth = 4,
      this.floor = 0xFFC8955F, this.wall = 0xFFF1EEE8, this.items = const []});
  final String name;
  final double width, depth;
  final int floor, wall;
  final List<Item> items;
  Room copyWith({String? name, int? floor, int? wall, List<Item>? items}) => Room(
      name: name ?? this.name, width: width, depth: depth,
      floor: floor ?? this.floor, wall: wall ?? this.wall, items: items ?? this.items);
  Map<String, dynamic> toJson() => {'name': name, 'w': width, 'd': depth,
      'floor': floor, 'wall': wall, 'items': [for (final i in items) i.toJson()]};
  factory Room.fromJson(Map<String, dynamic> j) => Room(
      name: j['name'], width: (j['w'] as num).toDouble(), depth: (j['d'] as num).toDouble(),
      floor: j['floor'], wall: j['wall'],
      items: [for (final i in j['items']) Item.fromJson(i)]);
}
