import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/editor.dart';
import '../data/ai_client.dart';
import '../data/repository.dart';
import '../domain/models.dart';

void showAssistant(BuildContext context) {
  showModalBottomSheet(context: context, isScrollControlled: true, showDragHandle: true,
      builder: (_) => const Assistant());
}

class Assistant extends ConsumerStatefulWidget {
  const Assistant({super.key});
  @override
  ConsumerState<Assistant> createState() => _AssistantState();
}

class _AssistantState extends ConsumerState<Assistant> {
  final input = TextEditingController(), keyInput = TextEditingController();
  bool busy = false;
  String? reply;
  List<Item> plan = [];

  @override
  void dispose() {
    input.dispose();
    keyInput.dispose();
    super.dispose();
  }

  Future<void> send(String key, String wish) async {
    if (wish.trim().isEmpty || busy) return;
    setState(() { busy = true; reply = null; plan = []; });
    try {
      final (text, items) = await askAi(key, ref.read(editorProvider).room, wish);
      if (mounted) setState(() { reply = text; plan = items; });
    } catch (error) {
      if (mounted) setState(() => reply = 'Не получилось: $error');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.read(repositoryProvider).prefs;
    final key = prefs.getString('api_key') ?? '';
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(child: AnimatedSize(
        duration: const Duration(milliseconds: 300),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('✨ ИИ-помощник', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          if (key.isEmpty) ...[
            const Text('Вставьте API-ключ Claude. Он хранится только на этом устройстве, без шифрования.'),
            TextField(controller: keyInput, obscureText: true,
                decoration: const InputDecoration(labelText: 'API-ключ')),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                await prefs.setString('api_key', keyInput.text.trim());
                if (mounted) setState(() {});
              },
              child: const Text('Сохранить'),
            ),
          ] else ...[
            Wrap(spacing: 8, children: [
              for (final q in ['Обставь уютную гостиную', 'Сделай спальню', 'Что ещё добавить?'])
                ActionChip(label: Text(q), onPressed: () => send(key, q)),
            ]),
            TextField(
              controller: input,
              onSubmitted: (v) => send(key, v),
              decoration: InputDecoration(
                hintText: 'Например: поставь диван у окна',
                suffixIcon: IconButton(icon: const Icon(Icons.send), onPressed: () => send(key, input.text)),
              ),
            ),
            const SizedBox(height: 12),
            if (busy) const LinearProgressIndicator(),
            if (reply != null) SelectableText(reply!),
            if (plan.isNotEmpty)
              FilledButton.icon(
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Расставить'),
                onPressed: () {
                  ref.read(editorProvider.notifier).setItems(plan);
                  Navigator.pop(context);
                },
              ),
            TextButton(
              onPressed: () async {
                await prefs.remove('api_key');
                if (mounted) setState(() {});
              },
              child: const Text('Сменить ключ'),
            ),
          ],
        ]),
      )),
    );
  }
}
