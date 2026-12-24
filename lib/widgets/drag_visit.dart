import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import 'dental.dart';
import 'ui.dart';

/// The visit being carried right now, so every place that can take it lights up.
final carried = ValueNotifier<Appointment?>(null);

String laneName(ApptStatus s) => switch (s) {
      ApptStatus.inChair => 'With the doctor',
      ApptStatus.waiting => 'Waiting',
      ApptStatus.booked => 'Coming later',
      ApptStatus.done || ApptStatus.missed => 'Done',
    };

/// Lets a visit card be picked up: drag with a mouse, hold then drag with a finger.
class CarryVisit extends StatelessWidget {
  final Appointment a;
  final Widget child;
  const CarryVisit({super.key, required this.a, required this.child});
  @override
  Widget build(BuildContext context) => _Carry(
        data: a,
        maxSimultaneousDrags: 1,
        // The card rides above a finger and below a mouse pointer, so the drop places stay readable.
        dragAnchorStrategy: (_, c, __) => isPhone(c) ? const Offset(135, 104) : const Offset(44, -10),
        onDragStarted: () {
          // The message from the last drop would cover the drop places.
          ScaffoldMessenger.of(context).removeCurrentSnackBar();
          carried.value = a;
        },
        // These two run even if the card has left the screen by then.
        onDragCompleted: () => carried.value = null,
        onDraggableCanceled: (_, __) => carried.value = null,
        feedback: _Lifted(a: a),
        childWhenDragging: Opacity(opacity: 0.35, child: child),
        child: child,
      );
}

/// The small card that follows the finger.
class _Lifted extends StatelessWidget {
  final Appointment a;
  const _Lifted({required this.a});
  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: Transform.rotate(
          angle: -0.025,
          child: Container(
            width: 270,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: T.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: T.brand, width: 1.5),
              boxShadow: const [BoxShadow(color: Color(0x2E18222D), blurRadius: 24, offset: Offset(0, 10))],
            ),
            child: Row(children: [
              VisitTile(a.reason),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.read<Store>().patient(a.patientId).name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(16, w: FontWeight.w600)),
                  Text('Token ${a.token} · ${timeOf(a.start)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(14, color: T.inkFaint)),
                ]),
              ),
            ]),
          ),
        ),
      );
}

/// A place a carried visit can be dropped. [open] is true while it could land here, [over] while it hovers.
class DropVisit extends StatelessWidget {
  final ApptStatus status;
  final Widget Function(BuildContext context, bool open, bool over) builder;
  const DropVisit({super.key, required this.status, required this.builder});
  @override
  Widget build(BuildContext context) => DragTarget<Appointment>(
        onWillAcceptWithDetails: (d) => d.data.status != status,
        onAcceptWithDetails: (d) {
          final s = context.read<Store>();
          HapticFeedback.mediumImpact();
          s.setStatus(d.data, status);
          toast(context, '${s.patient(d.data.patientId).name} · ${laneName(status)}');
        },
        builder: (_, over, __) => ValueListenableBuilder(
          valueListenable: carried,
          builder: (c, a, _) => builder(c, a != null && a.status != status, over.isNotEmpty),
        ),
      );
}

/// Drop places that slide in while a card is carried, always within reach.
class DropDock extends StatelessWidget {
  final List<ApptStatus> places;
  final bool fromTop;
  const DropDock({super.key, required this.places, this.fromTop = false});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: carried,
        builder: (_, a, __) {
          final show = a != null && places.any((p) => p != a.status);
          return IgnorePointer(
            ignoring: !show,
            child: AnimatedSlide(
              offset: Offset(0, show ? 0 : (fromTop ? -0.4 : 0.4)),
              duration: const Duration(milliseconds: 200),
              curve: T.ease,
              child: AnimatedOpacity(
                opacity: show ? 1 : 0,
                duration: const Duration(milliseconds: 160),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: T.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: T.line),
                    boxShadow: const [BoxShadow(color: Color(0x2618222D), blurRadius: 24, offset: Offset(0, 8))],
                  ),
                  child: Row(children: [
                    for (final (i, p) in places.indexed) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(child: DropVisit(status: p, builder: (_, open, over) => _Place(p, open: open, over: over))),
                    ],
                  ]),
                ),
              ),
            ),
          );
        },
      );
}

class _Place extends StatelessWidget {
  final ApptStatus status;
  final bool open, over;
  const _Place(this.status, {required this.open, required this.over});
  @override
  Widget build(BuildContext context) {
    final tone = over ? Colors.white : (open ? T.brand : T.inkFaint);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      height: 84,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(color: over ? T.brand : (open ? T.brandSoft : T.sunk), borderRadius: BorderRadius.circular(12)),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(
          switch (status) {
            ApptStatus.inChair => Icons.arrow_forward_rounded,
            ApptStatus.waiting => Icons.chair_outlined,
            ApptStatus.booked => Icons.schedule_rounded,
            _ => Icons.check_rounded,
          },
          size: 22,
          color: tone,
        ),
        const SizedBox(height: 4),
        Text(laneName(status), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.body(13, color: tone, w: FontWeight.w600, height: 1.2)),
      ]),
    );
  }
}

class _Carry extends Draggable<Appointment> {
  const _Carry({
    required super.child,
    required super.feedback,
    super.data,
    super.childWhenDragging,
    super.dragAnchorStrategy,
    super.maxSimultaneousDrags,
    super.onDragStarted,
    super.onDragCompleted,
    super.onDraggableCanceled,
  });
  @override
  MultiDragGestureRecognizer createRecognizer(GestureMultiDragStartCallback onStart) => _CarryRecognizer()..onStart = onStart;
}

/// Flutter's own Draggable starts after 1 px of mouse movement, which swallows shaky clicks on
/// the card's buttons, and starts at once on touch, which blocks scrolling.
class _CarryRecognizer extends MultiDragGestureRecognizer {
  _CarryRecognizer() : super(debugOwner: null);
  @override
  MultiDragPointerState createNewPointerState(PointerDownEvent e) =>
      e.kind == PointerDeviceKind.mouse ? _MousePointer(e.position, e.kind, gestureSettings) : _TouchPointer(e.position, e.kind, gestureSettings);
  @override
  String get debugDescription => 'carry visit';
}

class _MousePointer extends MultiDragPointerState {
  _MousePointer(super.initialPosition, super.kind, super.gestureSettings);
  @override
  void checkForResolutionAfterMove() {
    if (pendingDelta!.distance > 6) resolve(GestureDisposition.accepted);
  }

  @override
  void accepted(GestureMultiDragStartCallback starter) => starter(initialPosition);
}

class _TouchPointer extends MultiDragPointerState {
  _TouchPointer(super.initialPosition, super.kind, super.gestureSettings) {
    _hold = Timer(const Duration(milliseconds: 300), () {
      _hold = null;
      HapticFeedback.selectionClick();
      final start = _starter;
      if (start != null) {
        _starter = null;
        start(initialPosition);
      } else {
        resolve(GestureDisposition.accepted);
      }
    });
  }
  Timer? _hold;
  GestureMultiDragStartCallback? _starter;

  @override
  void accepted(GestureMultiDragStartCallback starter) => _hold == null ? starter(initialPosition) : _starter = starter;

  @override
  void checkForResolutionAfterMove() {
    // Moved before the hold finished: it is a scroll.
    if (_hold != null && pendingDelta!.distance > computeHitSlop(kind, gestureSettings)) {
      resolve(GestureDisposition.rejected);
      _stop();
    }
  }

  void _stop() {
    _hold?.cancel();
    _hold = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}
