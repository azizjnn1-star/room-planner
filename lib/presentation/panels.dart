import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/editor.dart';
import '../domain/models.dart';

const icons = {'sofa': Icons.weekend, 'table': Icons.table_restaurant, 'bed': Icons.bed,
  'wardrobe': Icons.door_sliding, 'tv': Icons.tv, 'fridge': Icons.kitchen,
  'plant': Icons.local_florist, 'rug': Icons.crop_landscape};

class CatalogPanel extends ConsumerStatefulWidget {
  const CatalogPanel({super.key, required this.wide});
  final bool wide;
  @override
  ConsumerState<CatalogPanel> createState() => _CatalogState();
}

class _CatalogState extends ConsumerState<CatalogPanel> {
  String tab = 'Мебель';

  Widget swatches(String title, List<int> colors, void Function(int) onTap) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(width: 50, child: Text(title)),
          for (final c in colors)
            InkWell(onTap: () => onTap(c), child: CircleAvatar(backgroundColor: Color(c))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final editor = ref.read(editorProvider.notifier);
    final entries = catalog.entries.where((e) => e.value.category == tab).toList();
    Widget card(MapEntry<String, Product> e) {
      final face = Card(
        color: const Color(0xFFF1F5FF),
        child: InkWell(
          onTap: () => editor.add(e.key),
          child: SizedBox(width: 110, height: 100, child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [Icon(icons[e.key], size: 34, color: const Color(0xFF2563EB)), Text(e.value.name)],
          )),
        ),
      );
      return Draggable<String>(
        data: e.key,
        affinity: widget.wide ? Axis.horizontal : Axis.vertical,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: Icon(icons[e.key], size: 48, color: const Color(0xFF2563EB)),
        child: face,
      );
    }

    final Widget body = switch (tab) {
      'Отделка' => ListView(children: [
          swatches('Пол', [0xFFC8955F, 0xFF8B5E3C, 0xFFE3C9A0, 0xFF9CA3AF], (c) => editor.finish(floor: c)),
          swatches('Стены', [0xFFF1EEE8, 0xFFDCE8F8, 0xFFE3EFE2, 0xFFF6E1D8], (c) => editor.finish(wall: c)),
        ]),
      'Клип' => const Center(child: Text('Клипы скоро появятся')),
      _ => widget.wide
          ? GridView.count(crossAxisCount: 2, padding: const EdgeInsets.all(12),
              children: [for (final e in entries) card(e)])
          : ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(8),
              children: [for (final e in entries) Center(child: card(e))]),
    };

    return Material(
      color: Colors.white,
      elevation: 8,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            for (final t in ['Мебель', 'Техника', 'Декор', 'Отделка', 'Клип'])
              ChoiceChip(label: Text(t), selected: tab == t, showCheckmark: false,
                  onSelected: (_) => setState(() => tab = t)),
          ]),
        ),
        Expanded(child: body),
      ]),
    );
  }
}

class SelectionBar extends ConsumerWidget {
  const SelectionBar({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.read(editorProvider.notifier);
    Widget button(IconData icon, String label, VoidCallback onTap) => TextButton(
        onPressed: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon), Text(label)]));
    return Card(
      color: Colors.white,
      elevation: 6,
      child: FittedBox(fit: BoxFit.scaleDown, child: Row(children: [
        button(Icons.rotate_right, 'Повернуть', e.rotate),
        button(Icons.remove, 'Меньше', () => e.resize(.9)),
        button(Icons.add, 'Больше', () => e.resize(1.1)),
        button(Icons.copy, 'Копия', e.duplicate),
        button(Icons.delete_outline, 'Удалить', e.remove),
      ])),
    );
  }
}
