import 'package:flutter/material.dart' hide Text;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../data/lang.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/whatsapp.dart';
import '../theme/tokens.dart';
import '../widgets/dental.dart';
import '../widgets/ui.dart';
import 'calendar.dart';
import 'doctor_today.dart';
import 'money.dart';
import 'new_patient.dart';
import 'patient_profile.dart';
import 'patients.dart';
import 'reminders.dart';
import 'shell.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});
  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  int tab = 0; // phone only

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final list = s.apptsOn(DateTime.now());
    final chair = list.where((a) => a.status == ApptStatus.inChair).toList();
    final waiting = list.where((a) => a.status == ApptStatus.waiting).toList();
    final expected = list.where((a) => a.status == ApptStatus.booked).toList();
    final done = list.where((a) => a.status == ApptStatus.done).toList();
    final phone = isPhone(context);
    final wide = MediaQuery.sizeOf(context).width >= 1180;
    final here = s.branch(s.workingBranch).name;
    final where = phone ? here : '$here front desk';

    return PageBody(children: [
      Rise(
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Today', style: T.display(phone ? 30 : 36)),
              const SizedBox(height: 2),
              Text('${DateFormat('EEE, d MMM').format(DateTime.now())}  ·  $where', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(14, color: T.inkFaint)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: T.brandSoft, borderRadius: BorderRadius.circular(999)),
            child: Text('${list.length} visits', style: T.body(13, color: T.brand, w: FontWeight.w600)),
          ),
          if (phone) ...[
            const SizedBox(width: 8),
            const LangButton(size: 40),
            const SizedBox(width: 8),
            Press(
              onTap: () => logoutFromPhone(context),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: T.surface, border: Border.all(color: T.line), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.logout_rounded, color: T.inkSoft, size: 18),
              ),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 16),
      Rise(index: 1, child: _ActionStrip(phone: phone)),
      const SizedBox(height: 16),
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
        const SizedBox(height: 12),
        Rise(index: 3, child: _DayTally(all: list)),
      ],
      const SizedBox(height: 12),
      const RemindersCard(),
      const SizedBox(height: 24),
      if (!phone)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: _Lane(title: 'Waiting', note: 'At clinic', items: waiting)),
          const SizedBox(width: 12),
          Expanded(child: _Lane(title: 'Coming later', note: 'Scheduled', items: expected)),
          const SizedBox(width: 12),
          Expanded(child: _Lane(title: 'Done', note: 'Ready for bill', items: done)),
        ])
      else ...[
        Segmented(
          labels: ['Waiting (${waiting.length})', 'Later (${expected.length})', 'Done (${done.length})'],
          index: tab,
          onTap: (i) => setState(() => tab = i),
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
            child: _Lane(title: null, items: [waiting, expected, done][tab]),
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
        decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: T.line)),
        child: Row(children: [
          const Icon(Icons.search_rounded, color: T.inkFaint, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text('Name, mobile or token', overflow: TextOverflow.ellipsis, style: T.body(15, color: T.inkFaint))),
        ]),
      ),
    );
    final add = Btn('New patient', icon: Icons.person_add_alt_1_outlined, kind: BtnKind.ghost, big: true, expand: phone, onTap: () => openNewPatient(context));
    final book = Btn('Book visit', icon: Icons.add_circle_outline_rounded, kind: BtnKind.teal, big: true, expand: phone, onTap: () => openBooking(context));
    if (phone) {
      return Column(children: [
        search,
        const SizedBox(height: 12),
        Row(children: [Expanded(child: add), const SizedBox(width: 8), Expanded(child: book)]),
      ]);
    }
    return Row(children: [Expanded(child: search), const SizedBox(width: 12), add, const SizedBox(width: 8), book]);
  }
}

/// Who is with the doctor, or who should go in next.
class _ChairCard extends StatelessWidget {
  final List<Appointment> chair;
  final Appointment? next;
  const _ChairCard({required this.chair, this.next});
  @override
  Widget build(BuildContext context) {
    final a = chair.firstOrNull ?? next;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(chair.isNotEmpty ? 'With the doctor now' : 'Next patient', style: T.display(18)),
      const SizedBox(height: 8),
      if (a != null)
        FocusCard(key: ValueKey(a.id), a: a)
      else
        Panel(
          child: Row(children: [
            const IconTile(Icons.event_available_outlined, bg: T.goodSoft, fg: T.good, size: 48),
            const SizedBox(width: 12),
            Expanded(child: Text('No one is waiting', style: T.body(16, color: T.inkSoft))),
          ]),
        ),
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
    final finished = all.where((a) => a.status == ApptStatus.done).length;
    final waiting = all.where((a) => a.status == ApptStatus.waiting).length;
    Widget row(IconData icon, String k, num v, {Color tone = T.ink}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            Icon(icon, size: 20, color: tone == T.ink ? T.inkFaint : tone),
            const SizedBox(width: 12),
            Expanded(child: Text(k, style: T.body(15, color: tone == T.ink ? T.inkSoft : tone))),
            CountUp(v, format: (n) => '$n', style: T.num(18, color: tone)),
          ]),
        );
    return Panel(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(child: Text('Today so far', style: T.display(18))),
          Press(
            onTap: () => ShellState.of(context)?.go(3),
            child: Text('Make a bill', style: T.body(14, color: T.brand, w: FontWeight.w500)),
          ),
        ]),
        const SizedBox(height: 8),
        row(Icons.chair_outlined, 'Waiting', waiting, tone: waiting > 0 ? T.warn : T.ink),
        row(Icons.check_circle_outline_rounded, 'Finished', finished),
        row(Icons.receipt_long_outlined, 'Bills made', bills.length),
      ]),
    );
  }
}

class _Lane extends StatelessWidget {
  final String? title;
  final String? note;
  final List<Appointment> items;
  const _Lane({required this.title, this.note, required this.items});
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
              child: Text('${items.length}', style: T.num(12, color: T.brand)),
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
        Padding(padding: const EdgeInsets.only(bottom: 8), child: Rise(index: i, child: VisitTicket(a: items[i]))),
    ]);
    if (title == null) return body;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: T.sunk, borderRadius: BorderRadius.circular(20)),
      child: body,
    );
  }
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

    final (String label, IconData icon, BtnKind kind, VoidCallback onTap) = switch (a.status) {
      ApptStatus.booked => ('Arrived', Icons.how_to_reg_outlined, BtnKind.soft, () => s.setStatus(a, ApptStatus.waiting)),
      ApptStatus.waiting => ('Send in', Icons.arrow_forward_rounded, BtnKind.teal, () => s.setStatus(a, ApptStatus.inChair)),
      ApptStatus.inChair => ('Done', Icons.check_rounded, BtnKind.teal, () => s.setStatus(a, ApptStatus.done)),
      ApptStatus.done || ApptStatus.missed => ('Make bill', Icons.receipt_long_outlined, BtnKind.teal, () => openNewBill(context, patient: p)),
    };
    final billed = a.status == ApptStatus.done && s.billsOf(p.id).any((bl) => sameDay(bl.date, a.start));
    final sub = 'Token ${a.token} · ${timeOf(a.start)}\n${a.reason}';

    return Panel(
      padding: const EdgeInsets.all(12),
      onTap: () => openPatient(context, p),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          VisitTile(a.reason),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(16, w: FontWeight.w600)),
              Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.body(14, color: T.inkFaint)),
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
            decoration: BoxDecoration(color: T.goodSoft, borderRadius: BorderRadius.circular(10)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.check_circle_rounded, size: 18, color: T.good),
              const SizedBox(width: 6),
              Text('Billed', style: T.body(15, color: T.good, w: FontWeight.w600)),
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
          message: tr(tip),
          child: Press(
            onTap: onTap,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: T.brandSoft, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 18, color: T.brand),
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
