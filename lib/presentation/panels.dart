import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/editor.dart';
import '../domain/models.dart';
import 'scene.dart';

const blue = Color(0xFF2F3BE0);
const tabs = {'Мебель': Icons.chair_outlined, 'Техника': Icons.tv, 'Декор': Icons.light_outlined,
  'Отделка': Icons.format_paint_outlined, 'Клип': Icons.movie_outlined};

class Thumb extends CustomPainter {
  Thumb(this.type);
  final String type;
  @override
  void paint(Canvas canvas, Size size) {
    final p = catalog[type]!;
    final side = [p.w, p.d, p.h].reduce((a, b) => a > b ? a : b);
    final cam = Camera(ty: p.h / 2, dist: side * 3.4);
    ScenePainter(itemFaces(Item('t', type, 0, 0), cam, size)).paint(canvas, size);
  }
  @override
  bool shouldRepaint(Thumb old) => old.type != type;
}

class CatalogPanel extends ConsumerStatefulWidget {
  const CatalogPanel({super.key, required this.wide});
  final bool wide;
  @override
  ConsumerState<CatalogPanel> createState() => _CatalogState();
}

class _CatalogState extends ConsumerState<CatalogPanel> {
  String tab = 'Мебель';
  bool walls = true;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(editorProvider);
    final e = ref.read(editorProvider.notifier);
    final item = state.item;

    Widget card(String key) {
      final box = Container(
        width: 100, height: 108, margin: const EdgeInsets.all(5),
        decoration: BoxDecoration(color: const Color(0xFFF6F4F1), borderRadius: BorderRadius.circular(18)),
        child: InkWell(
          onTap: () => e.add(key),
          child: Column(children: [
            Expanded(child: CustomPaint(size: Size.infinite, painter: Thumb(key))),
            Text(catalog[key]!.name, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
          ]),
        ),
      );
      return Draggable<String>(
        data: key,
        affinity: widget.wide ? Axis.horizontal : Axis.vertical,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: CustomPaint(size: const Size(90, 90), painter: Thumb(key)),
        child: box,
      );
    }

    Widget action(IconData icon, String label, VoidCallback onTap, [Color? color]) => InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(8), child: Column(mainAxisSize: MainAxisSize.min,
            children: [Icon(icon, color: color), const SizedBox(height: 6),
              Text(label, style: TextStyle(fontSize: 12, color: color))])));

    Widget body() {
      if (item != null) {
        return Column(children: [
          ListTile(title: Text(catalog[item.type]!.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              trailing: IconButton(icon: const Icon(Icons.close), onPressed: () => e.select(null))),
          FittedBox(fit: BoxFit.scaleDown, child: Row(children: [
            action(Icons.refresh, 'Повернуть', e.rotate),
            action(Icons.close_fullscreen, 'Меньше', () => e.resize(.9)),
            action(Icons.open_in_full, 'Больше', () => e.resize(1.1)),
            action(Icons.delete_outline, 'Удалить', e.remove, Colors.red),
            action(Icons.copy, 'Копия', e.duplicate),
          ])),
        ]);
      }
      if (tab == 'Клип') return const Center(child: Text('Клипы скоро появятся'));
      if (tab == 'Отделка') {
        final colors = walls
            ? [0xFFF1EBE1, 0xFFD5C3A5, 0xFFD39A62, 0xFFD9693F, 0xFFB95C4F, 0xFF9DAE88, 0xFF8FA5C4]
            : [0xFFD1945A, 0xFFA8703F, 0xFF76503A, 0xFFE4C698, 0xFFB7B2AA];
        return SingleChildScrollView(padding: const EdgeInsets.all(12), child: Column(children: [
          Row(children: [
            for (final (label, value) in [('Стены', true), ('Пол', false)])
              Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(
                  label: Text(label), selected: walls == value, showCheckmark: false,
                  onSelected: (_) => setState(() => walls = value))),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final c in colors)
              InkWell(
                onTap: () => walls ? e.finish(wall: c) : e.finish(floor: c),
                child: CircleAvatar(radius: 22, backgroundColor: Color(c),
                    child: c == (walls ? state.room.wall : state.room.floor)
                        ? const Icon(Icons.check, color: blue) : null),
              ),
          ]),
        ]));
      }
      final cards = [for (final p in catalog.entries) if (p.value.category == tab) card(p.key)];
      if (widget.wide) {
        return SingleChildScrollView(padding: const EdgeInsets.all(8), child: Wrap(children: cards));
      }
      return ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(8), children: cards),
      );
    }

    return Material(
      color: Colors.white,
      elevation: 12,
      shadowColor: Colors.black38,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: Column(children: [
        Expanded(child: body()),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
          child: Row(children: [
            for (final t in tabs.entries)
              Expanded(child: Material(
                color: tab == t.key ? const Color(0xFFE9EAFD) : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                child: FittedBox(fit: BoxFit.scaleDown, child: action(t.value, t.key, () {
                  e.select(null);
                  setState(() => tab = t.key);
                }, tab == t.key ? blue : null)),
              )),
          ]),
        ),
      ]),
    );
  }
}
