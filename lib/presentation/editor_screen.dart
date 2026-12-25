import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/editor.dart';
import 'assistant_sheet.dart';
import 'panels.dart';
import 'room_view.dart';
import 'scene.dart';

class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({super.key});
  @override
  ConsumerState<EditorScreen> createState() => _EditorState();
}

class _EditorState extends ConsumerState<EditorScreen> {
  final cam = Camera();
  bool night = false;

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
  Widget build(BuildContext context) {
    final s = ref.watch(editorProvider);
    final e = ref.read(editorProvider.notifier);
    final wide = MediaQuery.sizeOf(context).width > 800;
    Widget round(IconData icon, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(left: 6),
        child: IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black87),
            onPressed: () => setState(onTap), icon: Icon(icon)));
    final scene = Column(children: [
      Expanded(child: Stack(children: [
        Positioned.fill(child: RoomView(cam: cam, night: night)),
        Positioned(left: 14, top: 4, child: Chip(
            avatar: const Icon(Icons.straighten, size: 16),
            label: Text('${s.room.width.toInt()} × ${s.room.depth.toInt()} м · предметов: ${s.room.items.length}'))),
      ])),
      Padding(padding: const EdgeInsets.all(10), child: Row(children: [
        Expanded(child: Text(s.item == null ? 'Потяните для поворота' : 'Перетащите предмет',
            style: const TextStyle(color: Colors.black45))),
        IconButton.filled(
            tooltip: 'ИИ-помощник',
            style: IconButton.styleFrom(backgroundColor: blue),
            onPressed: () => showAssistant(context),
            icon: const Icon(Icons.auto_awesome)),
        round(night ? Icons.light_mode_outlined : Icons.dark_mode_outlined, () => night = !night),
        round(Icons.remove, () => cam.dist = (cam.dist * 1.15).clamp(11.0, 32.0)),
        round(Icons.add, () => cam.dist = (cam.dist / 1.15).clamp(11.0, 32.0)),
        round(Icons.center_focus_strong, cam.reset),
      ])),
    ]);
    final top = SafeArea(bottom: false, child: Padding(
      padding: const EdgeInsets.all(8),
      child: Row(children: [
        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back)),
        Expanded(child: InkWell(
          onTap: () => _rename(context, ref),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${s.room.name} ✎', overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            Text(s.saved ? 'Сохранено' : 'Сохранение…',
                style: const TextStyle(fontSize: 12, color: Colors.black45)),
          ]),
        )),
        IconButton(onPressed: s.past.isEmpty ? null : e.undo, icon: const Icon(Icons.undo)),
        IconButton(onPressed: s.future.isEmpty ? null : e.redo, icon: const Icon(Icons.redo)),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: blue),
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Вход пока не подключён'))),
          icon: const Icon(Icons.login), label: const Text('Войти')),
      ]),
    ));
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
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            decoration: BoxDecoration(gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: night
                    ? const [Color(0xFF9EA3C4), Color(0xFFD3D2DC)]
                    : const [Color(0xFFE9EEFB), Color(0xFFF6F2EC)])),
            child: Column(children: [
            top,
            Expanded(child: wide
                ? Row(children: [
                    Expanded(child: scene),
                    const SizedBox(width: 370, child: CatalogPanel(wide: true)),
                  ])
                : Column(children: [
                    Expanded(child: scene),
                    const CatalogPanel(wide: false),
                  ])),
          ])),
        ),
      ),
    );
  }
}
