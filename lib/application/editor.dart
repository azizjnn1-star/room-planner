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

  void add(String type, [double x = 0, double z = 0]) {
    final item = _clamp(Item('${DateTime.now().microsecondsSinceEpoch}', type, x, z));
    _commit(state.room.copyWith(items: [...state.room.items, item]), item.id);
  }

  Room _replace(Item n) => state.room.copyWith(
      items: [for (final i in state.room.items) i.id == n.id ? _clamp(n) : i]);

  // Без записи в историю: checkpoint() вызывается один раз перед перетаскиванием.
  void move(Item n) => _set(_replace(n), state.selected, state.past, state.future);

  void rotate() {
    final i = state.item;
    if (i != null) _commit(_replace(i.copyWith(angle: i.angle + pi / 4)));
  }

  void resize(double factor) {
    final i = state.item;
    if (i != null) _commit(_replace(i.copyWith(scale: (i.scale * factor).clamp(.5, 1.6))));
  }

  void duplicate() {
    final i = state.item;
    if (i != null) add(i.type, i.x + .3, i.z + .3);
    if (i != null) move(state.item!.copyWith(angle: i.angle, scale: i.scale));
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
