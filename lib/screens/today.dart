import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/whatsapp.dart';
import '../theme/tokens.dart';
import '../widgets/ui.dart';
import 'calendar.dart';
import 'money.dart';
import 'new_patient.dart';
import 'patient_profile.dart';
import 'patients.dart';
import 'shell.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});
  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  int tab = 0; // phone only
  Appointment? dragging; // the visit being dragged right now

  void _drag(Appointment? a) => setState(() => dragging = a);

  /// [before] is the visit it was dropped on. Null means the end of the list.
  void _dropOnWaiting(Appointment a, Appointment? before) {
    final s = context.read<Store>();
    final wasBooked = a.status == ApptStatus.booked;
    final queue = s.waitingOn(DateTime.now());
    // Taking the card out first shifts the cards below it up by one, so dragging
    // down onto a card lands just after it, and dragging up lands just before it.
    s.moveToWaiting(a, before == null ? queue.length : queue.indexOf(before));
    if (wasBooked) toast(context, '${_firstName(s, a)} is waiting now');
  }

  void _arrivedByTab(Appointment a) {
    final s = context.read<Store>()..setStatus(a, ApptStatus.waiting);
    toast(context, '${_firstName(s, a)} is waiting now');
    setState(() => tab = 0);
  }

  void _dropOnLater(Appointment a) {
    final s = context.read<Store>()..setStatus(a, ApptStatus.booked);
    toast(context, '${_firstName(s, a)} moved back to Coming later');
    if (isPhone(context)) setState(() => tab = 1);
  }

  String _firstName(Store s, Appointment a) => s.patient(a.patientId).name.split(' ').first;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final me = s.me!;
    final list = s.apptsOn(DateTime.now());
    final chair = list.where((a) => a.status == ApptStatus.inChair).toList();
    final waiting = s.waitingOn(DateTime.now());
    final expected = list.where((a) => a.status == ApptStatus.booked).toList();
    final done = list.where((a) => a.status == ApptStatus.done).toList();
    final phone = isPhone(context);
    final wide = MediaQuery.sizeOf(context).width >= 1180;
    final where = me.isDoctor
        ? (s.branchFilter == null ? 'Trident Dental' : '${s.branch(s.branchFilter!).name} branch')
        : '${s.branch(me.branchId!).name} front desk';

    final lanes = [
      _Lane(
        title: phone ? null : 'Waiting',
        note: 'At clinic',
        items: waiting,
        dragging: dragging,
        onDrag: _drag,
        dropHint: dragging?.status == ApptStatus.booked ? 'Drop here: patient arrived' : null,
        canDrop: (a) => a.status == ApptStatus.booked || a.status == ApptStatus.waiting,
        onDrop: _dropOnWaiting,
        reorder: true,
      ),
      _Lane(
        title: phone ? null : 'Coming later',
        note: 'Scheduled',
        items: expected,
        dragging: dragging,
        onDrag: _drag,
        dropHint: dragging?.status == ApptStatus.waiting ? 'Drop here: not arrived yet' : null,
        canDrop: (a) => a.status == ApptStatus.waiting,
        onDrop: (a, _) => _dropOnLater(a),
      ),
      _Lane(title: phone ? null : 'Done', note: 'Ready for bill', items: done),
    ];

    return PageBody(children: [
      Rise(
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Today', style: T.display(phone ? 30 : 36)),
              const SizedBox(height: 2),
              Text('${DateFormat('EEE, d MMM').format(DateTime.now())}  ·  $where', style: T.body(14, color: T.inkFaint)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: T.tealSoft, borderRadius: BorderRadius.circular(999)),
            child: Text('${list.length} visits', style: T.body(13, color: T.teal, w: FontWeight.w700)),
          ),
          if (phone) ...[
            const SizedBox(width: 8),
            Press(
              onTap: () => logoutFromPhone(context),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: T.surface, border: Border.all(color: T.line), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.logout_rounded, color: T.inkSoft, size: 18),
              ),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 18),
      const BranchBar(),
      if (me.isDoctor) const SizedBox(height: 14),
      Rise(index: 1, child: _ActionStrip(phone: phone)),
      const SizedBox(height: 18),
      if (wide)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(flex: 7, child: Rise(index: 2, child: _ChairCard(chair: chair, next: waiting.isEmpty ? null : waiting.first))),
            const SizedBox(width: 16),
            Expanded(flex: 4, child: Rise(index: 3, child: _DayTally(all: list))),
          ]),
        )
      else ...[
        Rise(index: 2, child: _ChairCard(chair: chair, next: waiting.isEmpty ? null : waiting.first)),
        const SizedBox(height: 14),
        Rise(index: 3, child: _DayTally(all: list)),
      ],
      const SizedBox(height: 24),
      if (!phone)
        // Equal-height lanes, so a card can be dropped anywhere in a column.
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: lanes[0]),
            const SizedBox(width: 14),
            Expanded(child: lanes[1]),
            const SizedBox(width: 14),
            Expanded(child: lanes[2]),
          ]),
        )
      else ...[
        // Only one lane fits on a phone, so the tabs themselves accept a dropped card.
        Stack(children: [
          Segmented(
            labels: ['Waiting (${waiting.length})', 'Later (${expected.length})', 'Done (${done.length})'],
            index: tab,
            onTap: (i) => setState(() => tab = i),
          ),
          if (dragging != null)
            Positioned.fill(
              child: Row(children: [
                Expanded(child: _TabDrop(on: dragging!.status == ApptStatus.booked, onDrop: _arrivedByTab)),
                Expanded(child: _TabDrop(on: dragging!.status == ApptStatus.waiting, onDrop: _dropOnLater)),
                const Spacer(),
              ]),
            ),
        ]),
        if (dragging != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              dragging!.status == ApptStatus.booked ? 'Drop on Waiting if the patient arrived' : 'Drop on Later if the patient has not arrived',
              textAlign: TextAlign.center,
              style: T.body(13, color: T.teal, w: FontWeight.w600),
            ),
          ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: T.ease,
          transitionBuilder: (c, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(position: Tween(begin: const Offset(0, 0.02), end: Offset.zero).animate(a), child: c),
          ),
          child: KeyedSubtree(
            key: ValueKey(tab),
            child: lanes[tab],
          ),
        ),
      ],
    ]);
  }
}

class _ActionStrip extends StatelessWidget {
  final bool phone;
  const _ActionStrip({required this.phone});
  @override
  Widget build(BuildContext context) {
    final search = Press(
      scale: 0.99,
      onTap: () => openPatientSearch(context),
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: T.line)),
        child: Row(children: [
          const Icon(Icons.search_rounded, color: T.inkFaint, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text('Search name, mobile, or token…', overflow: TextOverflow.ellipsis, style: T.body(15, color: T.inkFaint))),
        ]),
      ),
    );
    final add = Btn('New patient', icon: Icons.person_add_alt_1_outlined, kind: BtnKind.ghost, big: true, expand: phone, onTap: () => openNewPatient(context));
    final book = Btn('Book visit', icon: Icons.add_circle_outline_rounded, kind: BtnKind.teal, big: true, expand: phone, onTap: () => openBooking(context));
    if (phone) {
      return Column(children: [
        search,
        const SizedBox(height: 12),
        Row(children: [Expanded(child: add), const SizedBox(width: 10), Expanded(child: book)]),
      ]);
    }
    return Row(children: [Expanded(child: search), const SizedBox(width: 12), add, const SizedBox(width: 10), book]);
  }
}

/// The patient in the chair: a light card with a mint edge, the focus of the screen.
class _ChairCard extends StatelessWidget {
  final List<Appointment> chair;
  final Appointment? next;
  const _ChairCard({required this.chair, this.next});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: T.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: T.teal.withValues(alpha: 0.28), width: 1.5),
        boxShadow: T.float,
      ),
      child: chair.isEmpty
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _StatusPill('Chair is free', live: false),
              const SizedBox(height: 14),
              Text(next == null ? 'No one is waiting' : 'Next: ${s.patient(next!.patientId).name}', style: T.display(22)),
              const SizedBox(height: 4),
              Text(next == null ? 'New arrivals will show up here' : next!.reason, style: T.body(14.5, color: T.inkFaint)),
              if (next != null) ...[
                const SizedBox(height: 16),
                Btn('Call in ${s.patient(next!.patientId).name.split(' ').first}',
                    icon: Icons.arrow_forward_rounded, expand: true, onTap: () => s.setStatus(next!, ApptStatus.inChair)),
              ],
            ])
          : Column(children: [
              for (final a in chair) ...[
                _ChairRow(a: a),
                if (a != chair.last) const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider(height: 1, color: T.line)),
              ],
            ]),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String text;
  final bool live;
  const _StatusPill(this.text, {this.live = true});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: live ? T.tealSoft : T.sunk2, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: live ? T.teal : T.inkFaint, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(text, style: T.body(12.5, color: live ? T.teal : T.inkSoft, w: FontWeight.w700)),
        ]),
      );
}

class _ChairRow extends StatelessWidget {
  final Appointment a;
  const _ChairRow({required this.a});
  @override
  Widget build(BuildContext context) {
    final s = context.read<Store>();
    final p = s.patient(a.patientId);
    final b = s.branch(a.branchId);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const _StatusPill('In the chair now'),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: T.sunk, borderRadius: BorderRadius.circular(8), border: Border.all(color: T.line)),
          child: Text('Token #${a.token} · ${b.name}', style: T.num(12.5, color: T.ink)),
        ),
      ]),
      const SizedBox(height: 14),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: Text(p.name, style: T.display(isPhone(context) ? 22 : 26))),
        Text('${p.age} yrs', style: T.body(14, color: T.inkFaint)),
      ]),
      const SizedBox(height: 4),
      Text(a.reason, style: T.body(15, color: T.teal, w: FontWeight.w700)),
      if (p.alerts.isNotEmpty) ...[
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [for (final al in p.alerts) AlertTag(al)]),
      ],
      const SizedBox(height: 16),
      Row(children: [
        Expanded(
            child: Btn('Open record',
                icon: isPhone(context) ? null : Icons.folder_open_outlined, kind: BtnKind.soft, expand: true, onTap: () => openPatient(context, p))),
        const SizedBox(width: 10),
        Expanded(
          child: Btn('Mark done', icon: isPhone(context) ? null : Icons.check_circle_outline_rounded, expand: true, onTap: () {
            s.setStatus(a, ApptStatus.done);
            toast(context, '${p.name.split(' ').first} is done');
          }),
        ),
      ]),
    ]);
  }
}

class _DayTally extends StatelessWidget {
  final List<Appointment> all;
  const _DayTally({required this.all});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final today = dayOf(DateTime.now());
    final bills = s.billsBetween(today, today.add(const Duration(days: 1)));
    final collected = bills.fold(0, (t, b) => t + b.paid);
    final due = bills.fold(0, (t, b) => t + b.due);
    final finished = all.where((a) => a.status == ApptStatus.done).length;
    final doc = s.me!.isDoctor;
    Widget tile(String k, num v, Color bg, Color fg, {bool money = false}) => Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: T.body(12.5, color: fg.withValues(alpha: 0.8), w: FontWeight.w600)),
            const SizedBox(height: 4),
            CountUp(v, format: (n) => money ? rupee(n) : '$n', style: T.display(22, color: fg)),
          ]),
        );
    final tiles = [
      tile('Visits', all.length, T.sunk, T.ink),
      tile('Finished', finished, T.tealSoft, T.teal),
      if (doc) tile('Collected', collected, T.goodSoft, T.good, money: true),
      if (doc) tile('To collect', due, due > 0 ? T.dangerSoft : T.sunk, due > 0 ? T.danger : T.inkFaint, money: true),
      if (!doc) tile('Bills made', bills.length, T.goodSoft, T.good),
      if (!doc) tile('Waiting', all.where((a) => a.status == ApptStatus.waiting).length, T.warnSoft, T.warn),
    ];
    return Panel(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(child: Text('Today so far', style: T.display(18))),
          Press(
            onTap: () => ShellState.of(context)?.go(3),
            child: Text(doc ? 'Open money' : 'Make a bill', style: T.body(13, color: T.teal, w: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [Expanded(child: tiles[0]), const SizedBox(width: 10), Expanded(child: tiles[1])]),
        const SizedBox(height: 10),
        Row(children: [Expanded(child: tiles[2]), const SizedBox(width: 10), Expanded(child: tiles[3])]),
      ]),
    );
  }
}

class _Lane extends StatelessWidget {
  final String? title;
  final String? note;
  final List<Appointment> items;
  final Appointment? dragging;
  final ValueChanged<Appointment?>? onDrag; // null = cards here can't be dragged
  final String? dropHint;
  final bool Function(Appointment)? canDrop; // null = nothing can be dropped here
  final void Function(Appointment a, Appointment? before)? onDrop;
  final bool reorder;
  const _Lane({
    required this.title,
    this.note,
    required this.items,
    this.dragging,
    this.onDrag,
    this.dropHint,
    this.canDrop,
    this.onDrop,
    this.reorder = false,
  });

  Widget _card(int i) {
    final a = items[i];
    Widget card = VisitTicket(a: a);
    if (onDrag != null) card = _DragTicket(a: a, onDrag: onDrag!, child: card);
    card = Padding(padding: const EdgeInsets.only(bottom: 10), child: card);
    if (!reorder) return card;
    return DragTarget<Appointment>(
      onWillAcceptWithDetails: (d) => canDrop!(d.data),
      onAcceptWithDetails: (d) {
        if (d.data != a) onDrop!(d.data, a); // dropped on itself: leave it where it was
      },
      builder: (_, over, __) {
        // The line shows the side of this card where the dragged one will land.
        final from = over.isEmpty ? -1 : items.indexOf(over.first!);
        final below = from >= 0 && from < i;
        return Stack(clipBehavior: Clip.none, children: [
          card,
          if (over.isNotEmpty && over.first != a)
            Positioned(
              left: 0,
              right: 0,
              top: below ? null : -7,
              bottom: below ? 3 : null,
              child: Container(height: 4, decoration: BoxDecoration(color: T.teal, borderRadius: BorderRadius.circular(4))),
            ),
        ]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (title != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 12),
          child: Row(children: [
            Text(title!, style: T.display(17)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(999)),
              child: Text('${items.length}', style: T.num(12, color: T.teal)),
            ),
            const Spacer(),
            if (note != null) Text(note!, style: T.body(12, color: T.inkFaint)),
          ]),
        ),
      if (items.isEmpty)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 28),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: T.surface.withValues(alpha: 0.6), border: Border.all(color: T.line)),
          child: Center(child: Text('No one here', style: T.body(14, color: T.inkFaint))),
        ),
      for (var i = 0; i < items.length; i++)
        Rise(key: ValueKey(items[i].id), index: i, child: _card(i)),
      if (title != null && dropHint != null)
        Container(
          margin: EdgeInsets.only(top: items.isEmpty ? 10 : 0),
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: T.tealSoft, borderRadius: BorderRadius.circular(16), border: Border.all(color: T.teal.withValues(alpha: 0.4))),
          child: Text(dropHint!, style: T.body(13.5, color: T.teal, w: FontWeight.w700)),
        ),
    ]);
    if (title == null) return body;
    Widget lane(bool over) => AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: over ? T.tealSoft : T.sunk, borderRadius: BorderRadius.circular(20)),
          child: body,
        );
    if (canDrop == null) return lane(false);
    return DragTarget<Appointment>(
      onWillAcceptWithDetails: (d) => canDrop!(d.data),
      onAcceptWithDetails: (d) => onDrop!(d.data, null),
      builder: (_, over, __) => lane(over.isNotEmpty),
    );
  }
}

/// Lets a phone tab accept a dropped card. Lights up when the card is over it.
class _TabDrop extends StatelessWidget {
  final bool on;
  final ValueChanged<Appointment> onDrop;
  const _TabDrop({required this.on, required this.onDrop});
  @override
  Widget build(BuildContext context) => DragTarget<Appointment>(
        onWillAcceptWithDetails: (_) => on,
        onAcceptWithDetails: (d) => onDrop(d.data),
        builder: (_, over, __) => Container(
          decoration: BoxDecoration(
            color: T.teal.withValues(alpha: over.isNotEmpty ? 0.22 : 0),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: on ? T.teal : Colors.transparent, width: 1.5),
          ),
        ),
      );
}

/// Makes a visit card draggable: at once with a mouse, after a long press on touch
/// (a quick swipe must still scroll the page).
class _DragTicket extends StatefulWidget {
  final Appointment a;
  final ValueChanged<Appointment?> onDrag;
  final Widget child;
  const _DragTicket({required this.a, required this.onDrag, required this.child});
  @override
  State<_DragTicket> createState() => _DragTicketState();
}

class _DragTicketState extends State<_DragTicket> {
  EdgeDraggingAutoScroller? scroller;
  double width = 0;

  void _start() {
    width = context.size!.width; // the floating copy keeps the card's width
    final page = Scrollable.maybeOf(context);
    if (page != null) scroller = EdgeDraggingAutoScroller(page, velocityScalar: 30);
    widget.onDrag(widget.a);
  }

  /// Scrolls the page when the card is held near the top or bottom edge.
  void _move(DragUpdateDetails d) =>
      scroller?.startAutoScrollIfNecessary(Rect.fromCenter(center: d.globalPosition, width: 1, height: 120));

  void _end() {
    scroller?.stopAutoScroll();
    scroller = null;
    widget.onDrag(null);
  }

  @override
  void dispose() {
    scroller?.stopAutoScroll();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ghost = Builder(
      builder: (_) => SizedBox(
        width: width,
        child: Material(color: Colors.transparent, child: Opacity(opacity: 0.92, child: widget.child)),
      ),
    );
    // On touch, a small label above the finger, so the tabs and cards under it stay visible.
    final name = context.read<Store>().patient(widget.a.patientId).name;
    final label = FractionalTranslation(
      translation: const Offset(-0.5, -1.5),
      child: Material(
        color: T.teal,
        elevation: 6,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(name, style: T.body(15, color: Colors.white, w: FontWeight.w700)),
        ),
      ),
    );
    final faded = Opacity(opacity: 0.35, child: widget.child);
    return LongPressDraggable<Appointment>(
      data: widget.a,
      delay: const Duration(milliseconds: 300),
      maxSimultaneousDrags: 1,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: label,
      childWhenDragging: faded,
      onDragStarted: _start,
      onDragUpdate: _move,
      onDragEnd: (_) => _end(),
      child: _MouseDraggable(
        data: widget.a,
        maxSimultaneousDrags: 1,
        feedback: ghost,
        childWhenDragging: faded,
        onDragStarted: _start,
        onDragUpdate: _move,
        onDragEnd: (_) => _end(),
        child: widget.child,
      ),
    );
  }
}

/// A normal Draggable that ignores touch, so swiping on a card still scrolls.
class _MouseDraggable extends Draggable<Appointment> {
  const _MouseDraggable({
    required super.data,
    required super.child,
    required super.feedback,
    super.childWhenDragging,
    super.maxSimultaneousDrags,
    super.onDragStarted,
    super.onDragUpdate,
    super.onDragEnd,
  });
  @override
  MultiDragGestureRecognizer createRecognizer(GestureMultiDragStartCallback onStart) =>
      ImmediateMultiDragGestureRecognizer(supportedDevices: const {PointerDeviceKind.mouse, PointerDeviceKind.trackpad})..onStart = onStart;
}

/// One visit on the board. One clear, full-width action per state.
class VisitTicket extends StatelessWidget {
  final Appointment a;
  const VisitTicket({super.key, required this.a});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final p = s.patient(a.patientId);
    final b = s.branch(a.branchId);
    final showBranch = s.me!.isDoctor && s.branchFilter == null;

    final (String label, IconData icon, BtnKind kind, VoidCallback onTap) = switch (a.status) {
      ApptStatus.booked => ('Arrived', Icons.how_to_reg_outlined, BtnKind.soft, () => s.setStatus(a, ApptStatus.waiting)),
      ApptStatus.waiting => ('Send in', Icons.arrow_forward_rounded, BtnKind.teal, () => s.setStatus(a, ApptStatus.inChair)),
      ApptStatus.inChair => ('Done', Icons.check_rounded, BtnKind.teal, () => s.setStatus(a, ApptStatus.done)),
      ApptStatus.done || ApptStatus.missed => ('Make bill', Icons.receipt_long_outlined, BtnKind.teal, () => openNewBill(context, patient: p)),
    };
    final billed = a.status == ApptStatus.done && s.billsOf(p.id).any((bl) => sameDay(bl.date, a.start));
    final sub = [a.reason, timeOf(a.start), if (showBranch) b.name].join(' · ');

    return Panel(
      padding: const EdgeInsets.all(14),
      onTap: () => openPatient(context, p),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                TokenChip(a.token),
                const SizedBox(width: 8),
                Expanded(child: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(16, w: FontWeight.w700))),
              ]),
              const SizedBox(height: 4),
              Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.body(13.5, color: T.inkFaint)),
              if (p.alerts.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [for (final al in p.alerts) AlertTag(al)]),
              ],
            ]),
          ),
          const SizedBox(width: 8),
          if (a.status != ApptStatus.done) _MiniIcon(Icons.call_outlined, 'Call', () => WhatsApp.call(p.phone)),
          if (a.status != ApptStatus.done) _MiniIcon(Icons.chat_outlined, 'WhatsApp', () => WhatsApp.open(p.phone, WhatsApp.bookingText(p, a, b))),
        ]),
        const SizedBox(height: 12),
        if (billed)
          Container(
            height: 46,
            decoration: BoxDecoration(color: T.goodSoft, borderRadius: BorderRadius.circular(12)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.check_circle_rounded, size: 18, color: T.good),
              const SizedBox(width: 6),
              Text('Billed', style: T.body(14.5, color: T.good, w: FontWeight.w700)),
            ]),
          )
        else
          Btn(label, icon: icon, kind: kind, expand: true, onTap: onTap),
      ]),
    );
  }
}

class _MiniIcon extends StatelessWidget {
  final IconData icon;
  final String tip;
  final VoidCallback onTap;
  const _MiniIcon(this.icon, this.tip, this.onTap);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 6),
        child: Tooltip(
          message: tip,
          child: Press(
            onTap: onTap,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: T.tealSoft, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 18, color: T.teal),
            ),
          ),
        ),
      );
}

void openPatient(BuildContext context, Patient p) {
  Navigator.of(context).push(PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 340),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (_, __, ___) => PatientProfile(patientId: p.id),
    transitionsBuilder: (_, a, __, child) => FadeTransition(
      opacity: a,
      child: SlideTransition(
          position: Tween(begin: const Offset(0.04, 0), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: T.ease)),
          child: child),
    ),
  ));
}
