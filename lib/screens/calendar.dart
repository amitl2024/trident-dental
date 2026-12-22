import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/whatsapp.dart';
import '../theme/tokens.dart';
import '../widgets/ui.dart';
import 'patients.dart';
import 'shell.dart';
import 'today.dart';

enum CalView { day, week, month }

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime day = dayOf(DateTime.now());
  CalView? view;

  DateTime get weekStart => day.subtract(Duration(days: day.weekday - 1));

  void _shift(int dir) => setState(() {
        final v = view!;
        if (v == CalView.day) day = day.add(Duration(days: dir));
        if (v == CalView.week) day = day.add(Duration(days: 7 * dir));
        if (v == CalView.month) day = DateTime(day.year, day.month + dir, 1);
      });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final phone = isPhone(context);
    view ??= phone ? CalView.day : CalView.week;
    final title = switch (view!) {
      CalView.day => DateFormat('EEEE, d MMMM').format(day),
      CalView.week => '${DateFormat('d MMM').format(weekStart)} – ${DateFormat('d MMM').format(weekStart.add(const Duration(days: 5)))}',
      CalView.month => DateFormat('MMMM yyyy').format(day),
    };

    return PageBody(children: [
      PageHead('Calendar', sub: 'Tap a visit to open it', actions: [
        Btn('Book visit', icon: Icons.event_outlined, kind: BtnKind.teal, big: !phone, onTap: () => openBooking(context, date: day)),
      ]),
      const SizedBox(height: 22),
      const BranchBar(),
      if (s.me!.isDoctor) const SizedBox(height: 16),
      Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
        _ViewSwitch(view: view!, onChange: (v) => setState(() => view = v)),
        Row(mainAxisSize: MainAxisSize.min, children: [
          _Arrow(Icons.chevron_left_rounded, () => _shift(-1)),
          const SizedBox(width: 6),
          _Arrow(Icons.chevron_right_rounded, () => _shift(1)),
          const SizedBox(width: 12),
          Text(title, style: T.display(phone ? 19 : 22)),
        ]),
        if (!sameDay(day, DateTime.now()))
          TextButton(
            onPressed: () => setState(() => day = dayOf(DateTime.now())),
            child: Text('Back to today', style: T.body(14, color: T.teal, w: FontWeight.w600)),
          ),
      ]),
      const SizedBox(height: 18),
      if (view == CalView.day) ...[
        _DayStrip(selected: day, onPick: (d) => setState(() => day = d)),
        const SizedBox(height: 16),
        if (phone) _Agenda(day: day) else _Timeline(days: [day]),
      ],
      if (view == CalView.week) _Timeline(days: [for (var i = 0; i < 6; i++) weekStart.add(Duration(days: i))], onDayTap: (d) => setState(() {
            day = d;
            view = CalView.day;
          })),
      if (view == CalView.month) _Month(month: day, onPick: (d) => setState(() {
            day = d;
            view = CalView.day;
          })),
    ]);
  }
}

class _Arrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _Arrow(this.icon, this.onTap);
  @override
  Widget build(BuildContext context) => Press(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: T.line)),
          child: Icon(icon, color: T.ink),
        ),
      );
}

class _ViewSwitch extends StatelessWidget {
  final CalView view;
  final ValueChanged<CalView> onChange;
  const _ViewSwitch({required this.view, required this.onChange});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: T.sunk, borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final (v, l) in [(CalView.day, 'Day'), (CalView.week, 'Week'), (CalView.month, 'Month')])
            Press(
              onTap: () => onChange(v),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(color: v == view ? T.surface : Colors.transparent, borderRadius: BorderRadius.circular(12), boxShadow: v == view ? T.lift : null),
                child: Text(l, style: T.body(14.5, color: v == view ? T.ink : T.inkSoft, w: FontWeight.w800)),
              ),
            ),
        ]),
      );
}

class _DayStrip extends StatelessWidget {
  final DateTime selected;
  final ValueChanged<DateTime> onPick;
  const _DayStrip({required this.selected, required this.onPick});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final start = dayOf(DateTime.now()).subtract(const Duration(days: 1));
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 21,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (c, i) {
          final d = start.add(Duration(days: i));
          final on = sameDay(d, selected);
          final n = s.apptsOn(d).length;
          final sun = d.weekday == DateTime.sunday;
          return Press(
            onTap: () => onPick(d),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 64,
              decoration: BoxDecoration(
                color: on ? T.teal : T.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: on ? T.teal : T.line),
                boxShadow: on ? const [BoxShadow(color: Color(0x29005F59), blurRadius: 12, offset: Offset(0, 4))] : null,
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(DateFormat('EEE').format(d), style: T.body(11, color: on ? Colors.white70 : T.inkFaint)),
                const SizedBox(height: 2),
                Text('${d.day}', style: T.display(24, color: on ? Colors.white : T.ink)),
                const SizedBox(height: 4),
                Text(sun ? 'off' : (n == 0 ? '—' : '$n'), style: T.num(12, color: on ? Colors.white70 : T.inkFaint)),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// Hour-by-hour columns. One column = day view; six = week view.
class _Timeline extends StatelessWidget {
  final List<DateTime> days;
  final ValueChanged<DateTime>? onDayTap;
  const _Timeline({required this.days, this.onDayTap});

  static const hourH = 96.0;
  static const minDayW = 150.0; // narrower than this and the week scrolls sideways

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final multi = days.length > 1;
    final now = DateTime.now();

    // 9 am to 8 pm, and longer when a visit is earlier or later, so none is cut off.
    var startHour = 9, endHour = 20;
    for (final a in days.expand(s.apptsOn)) {
      final endMinute = a.start.hour * 60 + a.start.minute + a.minutes;
      startHour = min(startHour, a.start.hour);
      endHour = max(endHour, (endMinute / 60).ceil());
    }

    final grid = Column(children: [
      if (multi)
        Container(
          padding: const EdgeInsets.only(left: 64),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: T.line))),
          child: Row(children: [
            for (final d in days)
              Expanded(
                child: Press(
                  onTap: onDayTap == null ? null : () => onDayTap!(d),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Column(children: [
                      Text(DateFormat('EEE').format(d), style: T.body(11.5, color: sameDay(d, now) ? T.teal : T.inkFaint)),
                      const SizedBox(height: 4),
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: sameDay(d, now) ? T.teal : Colors.transparent, shape: BoxShape.circle),
                        child: Text('${d.day}', style: T.display(20, color: sameDay(d, now) ? Colors.white : T.ink)),
                      ),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      SizedBox(
        height: hourH * (endHour - startHour),
        child: LayoutBuilder(builder: (c, cons) {
          final colW = (cons.maxWidth - 64) / days.length;
          final children = <Widget>[];
          // hour lines
          for (var h = startHour; h < endHour; h++) {
            final y = (h - startHour) * hourH;
            children.add(Positioned(
              left: 0,
              right: 0,
              top: y,
              child: Row(children: [
                SizedBox(
                  width: 64,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 14, top: 6),
                    child: Text(DateFormat('h a').format(DateTime(2000, 1, 1, h)).toLowerCase(), style: T.body(12.5, color: T.inkFaint, w: FontWeight.w700)),
                  ),
                ),
                Expanded(child: Container(height: 1, color: T.line.withValues(alpha: h == startHour ? 0 : 1))),
              ]),
            ));
          }
          // column separators
          for (var i = 1; i < days.length; i++) {
            children.add(Positioned(top: 0, bottom: 0, left: 64 + colW * i, child: Container(width: 1, color: T.line.withValues(alpha: 0.7))));
          }
          // appointments
          for (var i = 0; i < days.length; i++) {
            for (final (a, lane, nLanes) in _lanes(s.apptsOn(days[i]))) {
              final top = ((a.start.hour + a.start.minute / 60) - startHour) * hourH;
              final height = a.minutes / 60 * hourH - 4;
              final laneW = (colW - 10) / nLanes;
              children.add(Positioned(
                top: top + 2,
                left: 64 + colW * i + 5 + laneW * lane,
                width: laneW - 4,
                height: height,
                child: _Block(a: a),
              ));
            }
          }
          // now line
          final todayIdx = days.indexWhere((d) => sameDay(d, now));
          final nowY = ((now.hour + now.minute / 60) - startHour) * hourH;
          if (todayIdx >= 0 && nowY > 0 && nowY < hourH * (endHour - startHour)) {
            children.add(Positioned(
              top: nowY - 5,
              left: 64 + colW * todayIdx - 5,
              width: colW + 5,
              child: Row(children: [
                Container(width: 8, height: 8, decoration: const BoxDecoration(color: T.danger, shape: BoxShape.circle)),
                Expanded(child: Container(height: 1.5, color: T.danger)),
              ]),
            ));
          }
          return Stack(children: children);
        }),
      ),
    ]);

    return Container(
      decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: T.line), boxShadow: T.lift),
      clipBehavior: Clip.antiAlias,
      child: !multi
          ? grid
          : LayoutBuilder(builder: (c, cons) {
              final need = 64 + minDayW * days.length;
              if (cons.maxWidth >= need) return grid;
              return SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(width: need, child: grid));
            }),
    );
  }

  /// Puts visits that overlap side by side. Gives each visit its lane and how many
  /// lanes its group needs, so a visit with no overlap gets the full width.
  static List<(Appointment, int, int)> _lanes(List<Appointment> sorted) {
    final out = <(Appointment, int, int)>[];
    var group = <(Appointment, int)>[];
    var laneEnds = <DateTime>[];
    void closeGroup() {
      out.addAll([for (final (a, lane) in group) (a, lane, laneEnds.length)]);
      group = [];
      laneEnds = [];
    }

    for (final a in sorted) {
      if (laneEnds.every((end) => !end.isAfter(a.start))) closeGroup();
      var lane = laneEnds.indexWhere((end) => !end.isAfter(a.start));
      if (lane < 0) {
        lane = laneEnds.length;
        laneEnds.add(a.end);
      } else {
        laneEnds[lane] = a.end;
      }
      group.add((a, lane));
    }
    closeGroup();
    return out;
  }
}

class _Block extends StatelessWidget {
  final Appointment a;
  const _Block({required this.a});
  @override
  Widget build(BuildContext context) {
    final s = context.read<Store>();
    final p = s.patient(a.patientId);
    final b = s.branch(a.branchId);
    final done = a.status == ApptStatus.done;
    final nameColor = done ? T.inkFaint : T.ink;
    Widget name(double size) =>
        Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(size, color: nameColor, w: FontWeight.w600, height: 1.25));
    // "10:30" is enough in a small block: the hour labels on the left show am or pm.
    Widget time(double size, {bool short = false}) => Text(short ? DateFormat('h:mm').format(a.start) : timeOf(a.start), maxLines: 1, softWrap: false, style: T.body(size, color: T.inkSoft, w: FontWeight.w600, height: 1.25));

    return Tooltip(
      message: '${p.name} · ${timeOf(a.start)} · ${a.reason}',
      waitDuration: const Duration(milliseconds: 400),
      child: Press(
        scale: 0.98,
        onTap: () => _showAppt(context, a),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 4, 6, 4),
          decoration: BoxDecoration(
            color: done ? T.sunk : b.color.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(6),
            border: Border(left: BorderSide(color: done ? T.line : b.color, width: 3)),
          ),
          child: ClipRect(
            child: LayoutBuilder(builder: (c, box) {
              // Three branches side by side in the week view leave too little width for one line.
              if (box.maxWidth < 120) {
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [name(12), time(10.5, short: box.maxWidth < 60)]);
              }
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: name(13.5)), const SizedBox(width: 6), time(12.5, short: box.maxWidth < 200)]),
                Text(a.reason, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(12, color: T.inkFaint, height: 1.25)),
              ]);
            }),
          ),
        ),
      ),
    );
  }
}

/// Phone day view: one readable row per visit, grouped by hour, instead of a cramped grid.
class _Agenda extends StatelessWidget {
  final DateTime day;
  const _Agenda({required this.day});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final list = [...s.apptsOn(day)]..sort((a, b) => a.start.compareTo(b.start));
    if (list.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 40),
        decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: T.line)),
        child: Center(child: Text('No visits on this day', style: T.body(14.5, color: T.inkFaint))),
      );
    }
    final now = DateTime.now();
    final byHour = <int, List<Appointment>>{};
    for (final a in list) {
      byHour.putIfAbsent(a.start.hour, () => []).add(a);
    }
    final showBranch = s.me!.isDoctor && s.branchFilter == null;
    final nowHour = sameDay(day, now) ? now.hour : -1;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final h in byHour.keys) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
          child: Row(children: [
            Text(DateFormat('h a').format(DateTime(2000, 1, 1, h)).toLowerCase(),
                style: T.body(13, color: h == nowHour ? T.teal : T.inkFaint, w: h == nowHour ? FontWeight.w600 : FontWeight.w400)),
            if (h == nowHour) ...[const SizedBox(width: 8), Text('Now', style: T.body(12, color: T.teal))],
            const SizedBox(width: 12),
            Expanded(child: Container(height: 1, color: h == nowHour ? T.teal.withValues(alpha: 0.4) : T.line)),
          ]),
        ),
        Container(
          decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: T.line)),
          child: Column(children: [
            for (final a in byHour[h]!) ...[
              _AgendaRow(a: a, showBranch: showBranch),
              if (a != byHour[h]!.last) const Divider(height: 1, thickness: 1, color: T.line, indent: 72),
            ],
          ]),
        ),
      ],
    ]);
  }
}

class _AgendaRow extends StatelessWidget {
  final Appointment a;
  final bool showBranch;
  const _AgendaRow({required this.a, required this.showBranch});
  @override
  Widget build(BuildContext context) {
    final s = context.read<Store>();
    final p = s.patient(a.patientId);
    final b = s.branch(a.branchId);
    final done = a.status == ApptStatus.done || a.status == ApptStatus.missed;
    final (String label, Color tone) = switch (a.status) {
      ApptStatus.booked => ('Booked', T.inkFaint),
      ApptStatus.waiting => ('Waiting', T.warn),
      ApptStatus.inChair => ('In chair', T.teal),
      ApptStatus.done => ('Done', T.good),
      ApptStatus.missed => ('Missed', T.danger),
    };
    return InkWell(
      onTap: () => _showAppt(context, a),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(children: [
          SizedBox(width: 46, child: Text(DateFormat('h:mm').format(a.start), style: T.num(14, color: done ? T.inkFaint : T.ink))),
          Container(width: 3, height: 32, margin: const EdgeInsets.only(right: 12), decoration: BoxDecoration(color: done ? T.line : b.color, borderRadius: BorderRadius.circular(2))),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(15, color: done ? T.inkSoft : T.ink, w: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(showBranch ? '${a.reason}  ·  ${b.name}' : a.reason, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(13, color: T.inkFaint)),
            ]),
          ),
          const SizedBox(width: 8),
          Text(label, style: T.body(12.5, color: tone, w: FontWeight.w600)),
        ]),
      ),
    );
  }
}

void _showAppt(BuildContext context, Appointment a) {
  final s = context.read<Store>();
  final p = s.patient(a.patientId);
  final b = s.branch(a.branchId);
  final status = switch (a.status) {
    ApptStatus.booked => 'Booked',
    ApptStatus.waiting => 'Waiting at clinic',
    ApptStatus.inChair => 'In the chair',
    ApptStatus.done => 'Finished',
    ApptStatus.missed => 'Did not come',
  };
  showPanel(context, title: p.name, width: 480, builder: (c) {
    return ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
      Wrap(spacing: 8, runSpacing: 8, children: [BranchTag(b), for (final al in p.alerts) AlertTag(al)]),
      const SizedBox(height: 18),
      Panel(
        child: Column(children: [
          for (final (k, v) in [
            ('When', DateFormat('EEEE, d MMM · h:mm a').format(a.start)),
            ('Reason', a.reason),
            ('Token', '${a.token}'),
            ('Status', status),
            ('WhatsApp', switch (a.reminder) { Reminder.scheduled => 'Reminder will go a day before', Reminder.sent => 'Reminder sent', Reminder.off => 'No reminder' }),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 96, child: Text(k, style: T.body(14.5, color: T.inkSoft, w: FontWeight.w600))),
                Expanded(child: Text(v, style: T.body(15.5, w: FontWeight.w700))),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 18),
      Btn('Open patient', icon: Icons.folder_open_rounded, kind: BtnKind.teal, big: true, expand: true, onTap: () {
        Navigator.pop(c);
        openPatient(context, p);
      }),
      const SizedBox(height: 10),
      Btn('Send WhatsApp message', icon: Icons.chat_rounded, kind: BtnKind.soft, big: true, expand: true, onTap: () {
        WhatsApp.open(p.phone, WhatsApp.bookingText(p, a, b));
      }),
      if (a.status == ApptStatus.booked) ...[
        const SizedBox(height: 10),
        Btn('Patient arrived', icon: Icons.how_to_reg_rounded, kind: BtnKind.ghost, big: true, expand: true, onTap: () {
          s.setStatus(a, ApptStatus.waiting);
          Navigator.pop(c);
        }),
        const SizedBox(height: 10),
        Btn('Cancel visit', icon: Icons.event_busy_rounded, kind: BtnKind.danger, big: true, expand: true, onTap: () {
          s.appts.remove(a);
          s.touch();
          Navigator.pop(c);
          toast(context, 'Visit cancelled');
        }),
      ],
    ]);
  });
}

class _Month extends StatelessWidget {
  final DateTime month;
  final ValueChanged<DateTime> onPick;
  const _Month({required this.month, required this.onPick});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final first = DateTime(month.year, month.month, 1);
    final start = first.subtract(Duration(days: first.weekday - 1));
    final phone = isPhone(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: T.line), boxShadow: T.lift),
      child: Column(children: [
        Row(children: [
          for (final d in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
            Expanded(child: Padding(padding: const EdgeInsets.all(8), child: Text(d, textAlign: TextAlign.center, style: T.body(11.5, color: T.inkFaint, w: FontWeight.w800)))),
        ]),
        for (var w = 0; w < 6; w++)
          Row(children: [
            for (var i = 0; i < 7; i++)
              Expanded(child: Builder(builder: (c) {
                final d = start.add(Duration(days: w * 7 + i));
                final inMonth = d.month == month.month;
                final list = s.apptsOn(d);
                final today = sameDay(d, DateTime.now());
                return Press(
                  onTap: () => onPick(d),
                  child: Container(
                    height: phone ? 64 : 96,
                    margin: const EdgeInsets.all(3),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: today ? T.tealSoft : (inMonth ? T.bg : Colors.transparent),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${d.day}', style: T.display(phone ? 16 : 19, color: inMonth ? T.ink : T.inkFaint.withValues(alpha: 0.5))),
                      const Spacer(),
                      if (list.isNotEmpty && inMonth)
                        phone
                            ? Container(width: 8, height: 8, decoration: const BoxDecoration(color: T.teal, shape: BoxShape.circle))
                            : Row(children: [
                                for (final b in s.branches.where((b) => list.any((a) => a.branchId == b.id)))
                                  Container(margin: const EdgeInsets.only(right: 3), width: 8, height: 8, decoration: BoxDecoration(color: b.color, shape: BoxShape.circle)),
                                const SizedBox(width: 4),
                                Text('${list.length}', style: T.num(13, color: T.inkSoft)),
                              ]),
                    ]),
                  ),
                );
              })),
          ]),
      ]),
    );
  }
}

// ───────────────────────── Booking

Future<void> openBooking(BuildContext context, {Patient? patient, DateTime? date}) =>
    showPanel(context, title: 'Book a visit', width: 600, builder: (c) => _Booking(patient: patient, date: date, outer: context));

class _Booking extends StatefulWidget {
  final Patient? patient;
  final DateTime? date;
  final BuildContext outer;
  const _Booking({this.patient, this.date, required this.outer});
  @override
  State<_Booking> createState() => _BookingState();
}

class _BookingState extends State<_Booking> {
  Patient? p;
  late DateTime day;
  TimeOfDay? slot;
  String reason = 'Check-up';
  bool remind = true;
  Appointment? booked;

  @override
  void initState() {
    super.initState();
    p = widget.patient;
    final d = widget.date ?? dayOf(DateTime.now());
    day = d.isBefore(dayOf(DateTime.now())) ? dayOf(DateTime.now()) : d;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final phone = isPhone(context);
    if (booked != null) return _success(s);
    final taken = p == null
        ? <DateTime>{}
        : s.appts.where((a) => a.branchId == p!.branchId && sameDay(a.start, day)).map((a) => a.start).toSet();
    final now = DateTime.now();
    final slots = [for (var h = 10; h < 20; h++) for (final m in [0, 30]) TimeOfDay(hour: h, minute: m)];

    return Column(children: [
      Expanded(
        child: ListView(padding: EdgeInsets.fromLTRB(phone ? 18 : 24, 8, phone ? 18 : 24, 24), children: [
          Text('Patient', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
          const SizedBox(height: 8),
          Press(
            onTap: () async {
              final picked = await openPatientSearch(context, pickOnly: true);
              if (picked != null) setState(() => p = picked);
            },
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: T.line)),
              child: Row(children: [
                if (p != null) Avatar(p!, color: s.branch(p!.branchId).color, size: 44) else const Icon(Icons.person_search_outlined, color: T.inkFaint, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(p?.name ?? 'Choose patient', style: T.body(17, color: p == null ? T.inkSoft : T.ink, w: FontWeight.w600)),
                ),
                Text(p == null ? '' : 'Change', style: T.body(14, color: T.teal, w: FontWeight.w700)),
              ]),
            ),
          ),
          const SizedBox(height: 22),
          Text('Day', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
          const SizedBox(height: 8),
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 30,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (c, i) {
                final d = dayOf(now).add(Duration(days: i));
                final on = sameDay(d, day);
                final sun = d.weekday == DateTime.sunday;
                return Press(
                  onTap: sun ? null : () => setState(() {
                    day = d;
                    slot = null;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 62,
                    decoration: BoxDecoration(color: on ? T.teal : T.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: on ? T.teal : T.line)),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(i == 0 ? 'Today' : (i == 1 ? 'Tmrw' : DateFormat('EEE').format(d)),
                          style: T.body(10.5, color: on ? T.tealSoft : T.inkFaint, w: FontWeight.w800)),
                      Text('${d.day}', style: T.display(22, color: on ? Colors.white : T.ink)),
                    ]),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 22),
          Text('Time', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
          const SizedBox(height: 8),
          LayoutBuilder(builder: (c, cons) {
            final cols = cons.maxWidth > 480 ? 5 : 4;
            final w = (cons.maxWidth - 8 * (cols - 1)) / cols;
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in slots)
                Builder(builder: (c) {
                  final at = DateTime(day.year, day.month, day.day, t.hour, t.minute);
                  final busy = taken.contains(at);
                  final past = at.isBefore(now);
                  final on = slot == t;
                  return SizedBox(
                    width: w,
                    child: Press(
                      onTap: busy || past ? null : () => setState(() => slot = t),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: on ? T.teal : (busy ? T.sunk : T.surface),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: on ? T.teal : T.line),
                        ),
                        child: Text(busy ? 'Taken' : DateFormat('h:mm').format(at),
                            style: T.num(15, color: on ? Colors.white : (busy ? T.inkFaint : T.ink), w: FontWeight.w700)),
                      ),
                    ),
                  );
                }),
            ]);
          }),
          const SizedBox(height: 22),
          Text('Reason', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final r in visitReasons) Pill(r, on: reason == r, onTap: () => setState(() => reason = r)),
          ]),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: T.surface, border: Border.all(color: T.line), borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              const Icon(Icons.chat_outlined, color: T.inkSoft, size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text('WhatsApp reminder a day before', style: T.body(15, w: FontWeight.w700))),
              Switch(value: remind, activeThumbColor: Colors.white, activeTrackColor: T.teal, onChanged: (v) => setState(() => remind = v)),
            ]),
          ),
        ]),
      ),
      Container(
        padding: EdgeInsets.fromLTRB(phone ? 18 : 24, 14, phone ? 18 : 24, 18),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: T.line))),
        child: Btn(
          p == null ? 'Choose patient first' : (slot == null ? 'Choose a time' : 'Book ${DateFormat('d MMM').format(day)}, ${slot!.format(context)}'),
          icon: Icons.check_rounded,
          kind: BtnKind.coral,
          big: true,
          expand: true,
          onTap: p == null || slot == null
              ? null
              : () {
                  final a = s.book(patientId: p!.id, start: DateTime(day.year, day.month, day.day, slot!.hour, slot!.minute), reason: reason, remind: remind);
                  setState(() => booked = a);
                },
        ),
      ),
    ]);
  }

  Widget _success(Store s) {
    final a = booked!;
    final b = s.branch(a.branchId);
    return ListView(padding: const EdgeInsets.all(24), children: [
      const SizedBox(height: 20),
      Center(
        child: Container(
          width: 120,
          height: 132,
          decoration: BoxDecoration(color: T.teal, borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x33005F59), blurRadius: 24, offset: Offset(0, 10))]),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('Token', style: T.body(13, color: Colors.white.withValues(alpha: 0.8), w: FontWeight.w600)),
            Text('#${a.token}', style: T.num(44, color: Colors.white, w: FontWeight.w700)),
          ]),
        ),
      ),
      const SizedBox(height: 22),
      Text('Visit booked', textAlign: TextAlign.center, style: T.display(32)),
      const SizedBox(height: 6),
      Text('${p!.name}\n${DateFormat('EEEE, d MMMM · h:mm a').format(a.start)}', textAlign: TextAlign.center, style: T.body(16.5, color: T.inkSoft, height: 1.5)),
      const SizedBox(height: 30),
      Btn('Send on WhatsApp', icon: Icons.chat_rounded, kind: BtnKind.teal, big: true, expand: true, onTap: () => WhatsApp.open(p!.phone, WhatsApp.bookingText(p!, a, b))),
      const SizedBox(height: 10),
      Btn('Done', kind: BtnKind.ghost, big: true, expand: true, onTap: () => Navigator.pop(context)),
    ]);
  }
}
