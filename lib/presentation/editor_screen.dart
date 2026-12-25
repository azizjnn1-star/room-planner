import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/editor.dart';
import 'panels.dart';
import 'room_view.dart';

class EditorScreen extends ConsumerWidget {
  const EditorScreen({super.key});

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    var name = ref.read(editorProvider).room.name;
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Название комнаты'),
      content: TextFormField(initialValue: name, autofocus: true, onChanged: (v) => name = v),
      actions: [FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Готово'))],
    ));
    if (ok == true && name.trim().isNotEmpty) ref.read(editorProvider.notifier).rename(name.trim());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(editorProvider);
    final e = ref.read(editorProvider.notifier);
    final wide = MediaQuery.sizeOf(context).width > 800;
    final scene = Stack(children: [
      const Positioned.fill(child: RoomView()),
      if (s.item != null)
        const Positioned(left: 8, right: 8, bottom: 12, child: Center(child: SelectionBar())),
    ]);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.delete): e.remove,
        const SingleActivator(LogicalKeyboardKey.keyR): e.rotate,
        for (final mac in [true, false]) ...{
          SingleActivator(LogicalKeyboardKey.keyZ, meta: mac, control: !mac): e.undo,
          SingleActivator(LogicalKeyboardKey.keyY, meta: mac, control: !mac): e.redo,
          SingleActivator(LogicalKeyboardKey.keyD, meta: mac, control: !mac): e.duplicate,
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.white,
            title: InkWell(
              onTap: () => _rename(context, ref),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.room.name, style: const TextStyle(fontSize: 18)),
                Text(s.saved ? 'Сохранено' : 'Сохранение…',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ]),
            ),
            actions: [
              IconButton(tooltip: 'Отменить', onPressed: s.past.isEmpty ? null : e.undo, icon: const Icon(Icons.undo)),
              IconButton(tooltip: 'Повторить', onPressed: s.future.isEmpty ? null : e.redo, icon: const Icon(Icons.redo)),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilledButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Вход пока не подключён'))),
                  child: const Text('Войти'),
                ),
              ),
            ],
          ),
          body: wide
              ? Row(children: [
                  Expanded(child: scene),
                  const SizedBox(width: 340, child: CatalogPanel(wide: true)),
                ])
              : Column(children: [
                  Expanded(child: scene),
                  const SizedBox(height: 230, child: CatalogPanel(wide: false)),
                ]),
        ),
      ),
    );
  }
}
