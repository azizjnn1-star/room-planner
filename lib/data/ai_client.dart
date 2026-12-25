import 'dart:convert';
import 'dart:io';
import 'dart:math';
import '../domain/models.dart';

Future<(String, List<Item>)> askAi(String key, Room room, String wish) async {
  final goods = catalog.entries
      .map((e) => '${e.key} (${e.value.name}, ${e.value.w}x${e.value.d} м)')
      .join(', ');
  final system = '''Ты дизайнер интерьера. Комната ${room.width}x${room.depth} м.
x от ${-room.width / 2} (левая стена с окном) до ${room.width / 2}, z от ${-room.depth / 2} (задняя стена) до ${room.depth / 2}.
angle в градусах, куда смотрит передняя сторона предмета: 0 = к +z, 90 = к +x, 180 = к -z, 270 = к -x.
Доступны только: $goods.
Сейчас стоят: ${jsonEncode([for (final i in room.items) i.toJson()])} (там угол "a" в радианах).
Ответь только JSON: {"reply":"краткий совет по-русски, что и куда поставить","items":[{"type":"sofa","x":0,"z":-1.5,"angle":0}]}
items - полная новая расстановка. Если расстановка не нужна, items пустой. Не перекрывай предметы (ковёр можно).''';
  final client = HttpClient();
  try {
    final request = await client.postUrl(Uri.https('api.anthropic.com', '/v1/messages'));
    request.headers
      ..set('x-api-key', key)
      ..set('anthropic-version', '2023-06-01')
      ..contentType = ContentType.json;
    request.add(utf8.encode(jsonEncode({
      'model': 'claude-haiku-5-5',
      'max_tokens': 4000,
      'system': system,
      'messages': [{'role': 'user', 'content': wish}],
    })));
    final response = await request.close().timeout(const Duration(seconds: 90));
    final body = jsonDecode(await response.transform(utf8.decoder).join());
    if (response.statusCode != 200) {
      throw Exception('${response.statusCode}: ${body['error']?['message']}');
    }
    final text = [
      for (final b in body['content']) if (b['type'] == 'text') b['text']
    ].join();
    final data = jsonDecode(text.substring(text.indexOf('{'), text.lastIndexOf('}') + 1));
    final stamp = DateTime.now().millisecondsSinceEpoch;
    double number(dynamic v) => (v as num? ?? 0).toDouble();
    return ('${data['reply']}', [
      for (final (i, m) in (data['items'] as List? ?? []).take(15).indexed)
        if (catalog.containsKey(m['type']))
          Item('ai$stamp$i', m['type'], number(m['x']), number(m['z']), number(m['angle']) * pi / 180)
    ]);
  } finally {
    client.close();
  }
}
