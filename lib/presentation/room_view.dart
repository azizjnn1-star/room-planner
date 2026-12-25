import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/editor.dart';
import '../domain/models.dart';
import 'scene.dart';

class RoomView extends ConsumerStatefulWidget {
  const RoomView({super.key, required this.cam, required this.night});
  final Camera cam;
  final bool night;
  @override
  ConsumerState<RoomView> createState() => _RoomViewState();
}

class _RoomViewState extends ConsumerState<RoomView> with TickerProviderStateMixin {
  late final AnimationController drop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700), value: 1)
    ..addListener(() => setState(() {}));
  late final AnimationController intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100));
  String? dropId;
  late final AnimationController glide = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 500))
    ..addListener(slide);
  Item? from;
  Offset push = Offset.zero, last = Offset.zero;
  bool blocked = false;

  void slide() {
    final item = ref.read(editorProvider).item;
    if (item == null || item.id != from?.id) return glide.stop();
    final k = Curves.easeOutCubic.transform(glide.value);
    ref.read(editorProvider.notifier)
        .move(item.copyWith(x: from!.x + push.dx * k, z: from!.z + push.dy * k));
  }

  @override
  void initState() {
    super.initState();
    intro.addListener(() => setState(
        () => cam.yaw = .15 + .6 * Curves.easeOutCubic.transform(intro.value)));
    intro.forward();
    glide.stop(); // создаёт контроллер до dispose()
  }

  @override
  void dispose() {
    drop.dispose();
    glide.dispose();
    intro.dispose();
    super.dispose();
  }

  Camera get cam => widget.cam;
  Item? drag;
  Offset? grab;
  double startDist = 18;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(editorProvider);
    final editor = ref.read(editorProvider.notifier);
    ref.listen(editorProvider, (previous, next) {
      final old = {for (final i in previous?.room.items ?? <Item>[]) i.id};
      final added = next.room.items.where((i) => !old.contains(i.id)).firstOrNull;
      if (added != null) {
        dropId = added.id;
        drop.forward(from: 0);
      }
    });
    return LayoutBuilder(builder: (context, box) {
      final size = box.biggest;
      String? hit(Offset p) => buildScene(ref.read(editorProvider).room, cam, size, night: widget.night)
          .reversed.where((f) => f.id != null && f.path.contains(p)).firstOrNull?.id;
      return DragTarget<String>(
        onAcceptWithDetails: (details) {
          final local = (context.findRenderObject() as RenderBox).globalToLocal(details.offset);
          final p = cam.floorPoint(local, size);
          if (p != null) editor.add(details.data, p.dx, p.dy);
        },
        builder: (context, _, __) => Listener(
          onPointerSignal: (e) {
            if (e is PointerScrollEvent) {
              setState(() => cam.dist = (cam.dist + e.scrollDelta.dy * .02).clamp(11.0, 32.0));
            }
          },
          child: GestureDetector(
            onTapUp: (t) => editor.select(hit(t.localPosition)),
            onScaleStart: (g) {
              glide.stop();
              intro.stop();
              startDist = cam.dist;
              drag = null;
              final id = g.pointerCount == 1 ? hit(g.localFocalPoint) : null;
              if (id == null) return;
              editor.select(id);
              editor.checkpoint();
              drag = ref.read(editorProvider).item;
              grab = cam.floorPoint(g.localFocalPoint, size);
            },
            onScaleUpdate: (g) {
              if (drag != null && grab != null) {
                final p = cam.floorPoint(g.localFocalPoint, size);
                if (p != null) {
                  last = g.localFocalPoint;
                  final ok = editor.move(
                      drag!.copyWith(x: drag!.x + p.dx - grab!.dx, z: drag!.z + p.dy - grab!.dy));
                  if (ok == blocked) {
                    setState(() => blocked = !ok);
                    if (!ok) HapticFeedback.lightImpact();
                  }
                }
                return;
              }
              setState(() {
                cam.yaw += g.focalPointDelta.dx * .008;
                cam.pitch = (cam.pitch + g.focalPointDelta.dy * .006).clamp(.2, 1.4);
                cam.dist = (startDist / g.scale).clamp(11.0, 32.0);
              });
            },
            onScaleEnd: (g) {
              if (drag == null) return;
              final a = cam.floorPoint(last, size);
              final b = cam.floorPoint(last + g.velocity.pixelsPerSecond * .1, size);
              drag = null;
              setState(() => blocked = false);
              if (a == null || b == null) return;
              push = b - a;
              if (push.distance > 1.2) push = push / push.distance * 1.2;
              from = ref.read(editorProvider).item;
              if (push.distance > .1) glide.forward(from: 0);
            },
            child: ClipRect(
              child: CustomPaint(
                size: size,
                painter: ScenePainter(buildScene(state.room, cam, size, night: widget.night, selected: state.selected, blocked: blocked,
                    dropId: dropId, lift: 1.4 * (1 - Curves.bounceOut.transform(drop.value)))),
              ),
            ),
          ),
        ),
      );
    });
  }
}
