import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/editor.dart';
import '../domain/presets.dart';
import 'editor_screen.dart';
import 'panels.dart';
import 'scene.dart';

class StartScreen extends ConsumerStatefulWidget {
  const StartScreen({super.key});
  @override
  ConsumerState<StartScreen> createState() => _StartState();
}

class _StartState extends ConsumerState<StartScreen> {
  static const plans = [('Прямоугольник', 5.0, 4.0), ('Квадрат', 4.0, 4.0), ('Просторная', 6.0, 5.0)];
  int plan = 0, type = 1;

  void open() => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditorScreen()));

  @override
  Widget build(BuildContext context) {
    final (name, w, d) = plans[plan];
    return Scaffold(body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
        const Text('Выберите планировку', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const Text('Пустая комната, остальное решаете вы', style: TextStyle(color: Colors.black45)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: [
          for (var i = 0; i < roomTypes.length; i++)
            ChoiceChip(label: Text(roomTypes[i]), selected: type == i,
                onSelected: (_) => setState(() => type = i)),
        ]),
        Expanded(child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          transitionBuilder: (child, a) => FadeTransition(
              opacity: a, child: ScaleTransition(scale: Tween(begin: .85, end: 1.0).animate(a), child: child)),
          child: LayoutBuilder(key: ValueKey('$type $plan'), builder: (_, box) => CustomPaint(size: box.biggest,
              painter: ScenePainter(buildScene(presetRoom(type, w, d), Camera(), box.biggest)))),
        )),
        Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        Text('${w.toInt()} × ${d.toInt()} м, ${(w * d).toInt()} м²'),
        const SizedBox(height: 14),
        Wrap(spacing: 8, children: [
          for (var i = 0; i < plans.length; i++)
            ChoiceChip(label: Text(plans[i].$1), selected: plan == i,
                onSelected: (_) => setState(() => plan = i)),
        ]),
        const SizedBox(height: 14),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: blue, minimumSize: const Size.fromHeight(56)),
          onPressed: () { ref.read(editorProvider.notifier).newRoom(presetRoom(type, w, d)); open(); },
          child: const Text('Начать  →'),
        ),
        TextButton(onPressed: open, child: const Text('Открыть мою комнату')),
      ])),
    ))));
  }
}
