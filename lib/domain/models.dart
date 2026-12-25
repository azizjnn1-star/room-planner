class Box {
  const Box(this.x, this.y, this.z, this.w, this.h, this.d, this.color);
  final double x, y, z, w, h, d; // y — низ блока
  final int color;
}

class Product {
  const Product(this.name, this.category, this.w, this.d, this.boxes);
  final String name, category;
  final double w, d;
  final List<Box> boxes;
}

const catalog = <String, Product>{
  'sofa': Product('Диван', 'Мебель', 2, .9, [
    Box(0, 0, 0, 2, .42, .9, 0xFF5B7DB1),
    Box(0, .42, -.33, 2, .45, .24, 0xFF4C6A99),
    Box(-.9, .42, .1, .2, .22, .66, 0xFF4C6A99),
    Box(.9, .42, .1, .2, .22, .66, 0xFF4C6A99),
  ]),
  'table': Product('Стол', 'Мебель', 1.2, .7, [
    Box(0, .7, 0, 1.2, .07, .7, 0xFFC89B6D),
    Box(-.52, 0, 0, .08, .7, .6, 0xFF8A6446),
    Box(.52, 0, 0, .08, .7, .6, 0xFF8A6446),
  ]),
  'bed': Product('Кровать', 'Мебель', 1.6, 2, [
    Box(0, 0, 0, 1.6, .4, 2, 0xFFD9D4CC),
    Box(0, .4, -.93, 1.6, .55, .14, 0xFF8A6446),
    Box(0, .4, -.62, 1.2, .14, .4, 0xFFFFFFFF),
  ]),
  'wardrobe': Product('Шкаф', 'Мебель', 1.2, .6, [Box(0, 0, 0, 1.2, 2.1, .6, 0xFFE8E2D8)]),
  'tv': Product('Телевизор', 'Техника', 1.4, .4, [
    Box(0, 0, 0, 1.4, .45, .4, 0xFFB98F66),
    Box(0, .5, 0, 1.2, .7, .06, 0xFF222831),
  ]),
  'fridge': Product('Холодильник', 'Техника', .7, .7, [Box(0, 0, 0, .7, 1.85, .7, 0xFFDDE3EA)]),
  'plant': Product('Растение', 'Декор', .5, .5, [
    Box(0, 0, 0, .3, .35, .3, 0xFFC56F4E),
    Box(0, .35, 0, .5, .6, .5, 0xFF4E9A62),
  ]),
  'rug': Product('Ковёр', 'Декор', 2, 1.4, [Box(0, 0, 0, 2, .015, 1.4, 0xFFB7C4E0)]),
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
