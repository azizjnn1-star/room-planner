import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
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

class _RoomViewState extends ConsumerState<RoomView> {
  Camera get cam => widget.cam;
  Item? drag;
  Offset? grab;
  double startDist = 18;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(editorProvider);
    final editor = ref.read(editorProvider.notifier);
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
                  editor.move(drag!.copyWith(x: drag!.x + p.dx - grab!.dx, z: drag!.z + p.dy - grab!.dy));
                }
                return;
              }
              setState(() {
                cam.yaw += g.focalPointDelta.dx * .008;
                cam.pitch = (cam.pitch + g.focalPointDelta.dy * .006).clamp(.2, 1.4);
                cam.dist = (startDist / g.scale).clamp(11.0, 32.0);
              });
            },
            child: ClipRect(
              child: CustomPaint(
                size: size,
                painter: ScenePainter(buildScene(state.room, cam, size, night: widget.night, selected: state.selected)),
              ),
            ),
          ),
        ),
      );
    });
  }
}
