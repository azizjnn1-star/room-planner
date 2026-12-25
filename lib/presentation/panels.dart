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
  bool walls = true, open = true;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(editorProvider);
    final e = ref.read(editorProvider.notifier);
    final item = state.item;
    final title = item != null ? catalog[item.type]!.name : tab;
    final isCatalog = item == null && tab != 'Отделка' && tab != 'Клип';

    Widget card(String key, int index) {
      final look = Press(
        onTap: () => e.add(key),
        child: Container(
          width: 100, height: 108, margin: const EdgeInsets.all(5),
          padding: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(color: const Color(0xFFF7F5F2), borderRadius: BorderRadius.circular(20),
              boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 8, offset: Offset(0, 3))]),
          child: Column(children: [
            Expanded(child: CustomPaint(size: Size.infinite, painter: Thumb(key))),
            Text(catalog[key]!.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
      return Pop(index, Draggable<String>(
        data: key,
        affinity: widget.wide ? Axis.horizontal : Axis.vertical,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: CustomPaint(size: const Size(110, 110), painter: Thumb(key)),
        childWhenDragging: Opacity(opacity: .35, child: look),
        child: look,
      ));
    }

    Widget action(int index, IconData icon, String label, VoidCallback onTap, [Color color = Colors.black87]) =>
        Pop(index, Press(onTap: onTap, child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircleAvatar(radius: 26, backgroundColor: color.withAlpha(18), child: Icon(icon, color: color)),
            const SizedBox(height: 6),
            Text(label, style: TextStyle(fontSize: 12, color: color)),
          ]),
        )));

    Widget body() {
      if (item != null) {
        return Center(child: FittedBox(fit: BoxFit.scaleDown, child: Row(children: [
          action(0, Icons.refresh, 'Повернуть', e.rotate),
          action(1, Icons.close_fullscreen, 'Меньше', () => e.resize(.9)),
          action(2, Icons.open_in_full, 'Больше', () => e.resize(1.1)),
          action(3, Icons.delete_outline, 'Удалить', e.remove, Colors.red),
          action(4, Icons.copy, 'Копия', e.duplicate),
        ])));
      }
      if (tab == 'Клип') return const Center(child: Text('Клипы скоро появятся'));
      if (tab == 'Отделка') {
        final colors = walls
            ? [0xFFF1EBE1, 0xFFD5C3A5, 0xFFD39A62, 0xFFD9693F, 0xFFB95C4F, 0xFF9DAE88, 0xFF8FA5C4]
            : [0xFFD1945A, 0xFFA8703F, 0xFF76503A, 0xFFE4C698, 0xFFB7B2AA];
        final current = walls ? state.room.wall : state.room.floor;
        return SingleChildScrollView(padding: const EdgeInsets.symmetric(horizontal: 16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(spacing: 8, children: [
              for (final (label, value) in [('Стены', true), ('Пол', false)])
                ChoiceChip(label: Text(label), selected: walls == value, showCheckmark: false,
                    onSelected: (_) => setState(() => walls = value)),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final (i, c) in colors.indexed)
                Pop(i, Press(
                  onTap: () => walls ? e.finish(wall: c) : e.finish(floor: c),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 48, height: 48,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Color(c),
                        border: Border.all(width: 3, color: c == current ? blue : Colors.white)),
                    child: c == current ? const Icon(Icons.check, color: blue) : null,
                  ),
                )),
            ]),
          ],
        ));
      }
      final cards = [
        for (final (i, p) in catalog.entries.where((p) => p.value.category == tab).indexed) card(p.key, i)
      ];
      if (widget.wide) {
        return SingleChildScrollView(padding: const EdgeInsets.all(8), child: Wrap(children: cards));
      }
      return ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(8), children: cards),
      );
    }

    final content = Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
        child: Row(children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
          if (isCatalog && !widget.wide) const Text('Листайте →', style: TextStyle(color: Colors.black38)),
          if (item != null || !widget.wide)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => item != null ? e.select(null) : setState(() => open = false),
            )
          else
            const SizedBox(height: 40),
        ]),
      ),
      Expanded(child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        transitionBuilder: (child, a) => FadeTransition(opacity: a, child: SlideTransition(
            position: Tween(begin: const Offset(0, .18), end: Offset.zero).animate(a), child: child)),
        child: SizedBox.expand(key: ValueKey(item?.id ?? '$tab$walls'), child: body()),
      )),
    ]);

    final nav = Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
      child: Row(children: [
        for (final t in tabs.entries)
          Expanded(child: Press(
            onTap: () {
              final same = tab == t.key && item == null;
              e.select(null);
              setState(() {
                open = !(same && open);
                tab = t.key;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                  color: tab == t.key ? const Color(0xFFE9EAFD) : const Color(0x00E9EAFD),
                  borderRadius: BorderRadius.circular(18)),
              child: Column(children: [
                AnimatedScale(
                    scale: tab == t.key ? 1.2 : 1,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutBack,
                    child: Icon(t.value, color: tab == t.key ? blue : Colors.black54)),
                const SizedBox(height: 4),
                FittedBox(child: Text(t.key, style: TextStyle(fontSize: 12,
                    color: tab == t.key ? blue : Colors.black54))),
              ]),
            ),
          )),
      ]),
    );

    return Material(
      color: Colors.white,
      elevation: 14,
      shadowColor: Colors.black38,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: widget.wide
          ? Column(children: [Expanded(child: content), nav])
          : Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                height: open || item != null ? 176 : 0,
                child: ClipRect(child: OverflowBox(
                    alignment: Alignment.topCenter, minHeight: 176, maxHeight: 176, child: content)),
              ),
              nav,
            ]),
    );
  }
}

/// Карточки появляются по очереди.
class Pop extends StatelessWidget {
  const Pop(this.index, this.child, {super.key});
  final int index;
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 260 + index * 70),
      curve: Curves.easeOutBack,
      child: child,
      builder: (_, v, c) => Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform.translate(offset: Offset(0, 28 * (1 - v)), child: c)));
}

/// Кнопка, которая пружинит при нажатии.
class Press extends StatefulWidget {
  const Press({super.key, required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool down = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => down = true),
        onTapUp: (_) => setState(() => down = false),
        onTapCancel: () => setState(() => down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
            scale: down ? .9 : 1, duration: const Duration(milliseconds: 120), child: widget.child),
      ));
}
