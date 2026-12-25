import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repository.dart';
import '../domain/models.dart';

class EditorState {
  const EditorState(this.room, {this.selected, this.past = const [], this.future = const [], this.saved = true});
  final Room room;
  final String? selected;
  final List<Room> past, future;
  final bool saved;
  Item? get item => room.items.where((i) => i.id == selected).firstOrNull;
}

final editorProvider = NotifierProvider<Editor, EditorState>(Editor.new);

class Editor extends Notifier<EditorState> {
  @override
  EditorState build() => EditorState(ref.read(repositoryProvider).load());

  void _set(Room room, String? selected, List<Room> past, List<Room> future) {
    state = EditorState(room, selected: selected, past: past, future: future, saved: false);
    ref.read(repositoryProvider).save(room).then((ok) {
      if (ok && identical(state.room, room)) {
        state = EditorState(room, selected: state.selected, past: state.past, future: state.future);
      }
    });
  }

  void checkpoint() => _set(state.room, state.selected, [...state.past, state.room], []);
  void _commit(Room room, [String? selected]) =>
      _set(room, selected ?? state.selected, [...state.past, state.room], []);

  void select(String? id) => state = EditorState(state.room,
      selected: id, past: state.past, future: state.future, saved: state.saved);

  Item _clamp(Item i) {
    final p = catalog[i.type]!, c = cos(i.angle).abs(), s = sin(i.angle).abs();
    final mx = max(0.0, (state.room.width - (p.w * c + p.d * s) * i.scale) / 2);
    final mz = max(0.0, (state.room.depth - (p.w * s + p.d * c) * i.scale) / 2);
    return i.copyWith(x: i.x.clamp(-mx, mx), z: i.z.clamp(-mz, mz));
  }

  /// Пересечение повёрнутых прямоугольников (теорема о разделяющей оси).
  bool _overlap(Item a, Item b) {
    (double, double) u(Item i) => (cos(i.angle), -sin(i.angle));
    (double, double) v(Item i) => (sin(i.angle), cos(i.angle));
    double dot((double, double) p, (double, double) q) => p.$1 * q.$1 + p.$2 * q.$2;
    double reach(Item i, (double, double) axis) =>
        (catalog[i.type]!.w * dot(u(i), axis).abs() + catalog[i.type]!.d * dot(v(i), axis).abs()) * i.scale / 2;
    return [u(a), v(a), u(b), v(b)].every((axis) =>
        dot((a.x - b.x, a.z - b.z), axis).abs() < reach(a, axis) + reach(b, axis) - .01);
  }

  // ковёр лежит на полу и никому не мешает
  Set<String> _blockers(Item n) => {
        for (final o in state.room.items)
          if (o.id != n.id && o.type != 'rug' && n.type != 'rug' && _overlap(n, o)) o.id
      };

  Item? _nearest(Item n) {
    for (var r = 0.0; r < 6; r += .1) {
      for (var k = 0; k < 16; k++) {
        final m = _clamp(n.copyWith(x: n.x + r * cos(k * pi / 8), z: n.z + r * sin(k * pi / 8)));
        if (_blockers(m).isEmpty) return m;
      }
    }
    return null;
  }

  String _newId() => '${DateTime.now().microsecondsSinceEpoch}';

  void _insert(Item wanted) {
    final item = _nearest(wanted) ?? _clamp(wanted);
    _commit(state.room.copyWith(items: [...state.room.items, item]), item.id);
  }

  void add(String type, [double x = 0, double z = 0]) => _insert(Item(_newId(), type, x, z));

  Room _replace(Item n) => state.room.copyWith(
      items: [for (final i in state.room.items) i.id == n.id ? _clamp(n) : i]);

  /// Без записи в историю. Возвращает false, если предмет во что-то упёрся.
  bool move(Item n) {
    final old = state.room.items.where((i) => i.id == n.id).firstOrNull;
    if (old == null) return false;
    final already = _blockers(old);
    final target = _clamp(n);
    // если прямо нельзя, скользим вдоль препятствия
    for (final m in [target, _clamp(old.copyWith(x: n.x)), _clamp(old.copyWith(z: n.z))]) {
      if (_blockers(m).difference(already).isEmpty) {
        _set(_replace(m), state.selected, state.past, state.future);
        return identical(m, target);
      }
    }
    return false;
  }

  void _change(Item n) {
    final m = _nearest(n);
    if (m != null) _commit(_replace(m));
  }

  void rotate() {
    final i = state.item;
    if (i != null) _change(i.copyWith(angle: i.angle + pi / 4));
  }

  void resize(double factor) {
    final i = state.item;
    if (i != null) _change(i.copyWith(scale: (i.scale * factor).clamp(.5, 1.6)));
  }

  void duplicate() {
    final i = state.item;
    if (i != null) _insert(i.copyWith(id: _newId(), x: i.x + .3, z: i.z + .3));
  }

  void remove() {
    if (state.item == null) return;
    _commit(state.room.copyWith(items: state.room.items.where((i) => i.id != state.selected).toList()));
  }

  void newRoom(Room room) => _commit(room);
  void setItems(List<Item> items) =>
      _commit(state.room.copyWith(items: [for (final i in items) _clamp(i)]));
  void rename(String name) => _commit(state.room.copyWith(name: name));
  void finish({int? floor, int? wall}) => _commit(state.room.copyWith(floor: floor, wall: wall));

  void undo() {
    if (state.past.isEmpty) return;
    _set(state.past.last, null, state.past.sublist(0, state.past.length - 1), [state.room, ...state.future]);
  }

  void redo() {
    if (state.future.isEmpty) return;
    _set(state.future.first, null, [...state.past, state.room], state.future.sublist(1));
  }
}
