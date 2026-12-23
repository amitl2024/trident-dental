import 'package:flutter/material.dart' hide Text;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import '../widgets/dental.dart';
import '../widgets/ui.dart';
import 'calendar.dart';
import 'collect.dart';
import 'money.dart';
import 'new_patient.dart';
import 'patients.dart';
import 'reminders.dart';
import 'shell.dart';
import 'today.dart';

const _onBrand = Color(0xFFDCE8F8);

/// The doctor's day at the branch they are sitting in: who is here, who is next.
class DoctorToday extends StatelessWidget {
  const DoctorToday({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final list = s.apptsOn(DateTime.now());
    List<Appointment> having(ApptStatus st) => list.where((a) => a.status == st).toList();
    final current = having(ApptStatus.inChair).firstOrNull;
    final waiting = having(ApptStatus.waiting);
    final next = current == null ? waiting.firstOrNull : null;
    final queue = waiting.where((a) => a != next).toList();
    final later = having(ApptStatus.booked);
    final done = having(ApptStatus.done);

    final focus = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Title(current != null ? 'With you now' : 'Next patient'),
      if ((current ?? next) case final a?)
        FocusCard(key: ValueKey(a.id), a: a)
      else
        Panel(
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            const IconTile(Icons.event_available_outlined, bg: T.goodSoft, fg: T.good, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Text(later.isEmpty ? 'No more patients today' : 'No one is waiting. The next visit is at ${timeOf(later.first.start)}.',
                  style: T.body(16, color: T.inkSoft)),
            ),
          ]),
        ),
    ]);
    final queues = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (queue.isNotEmpty || current != null) _Section('Waiting', queue, empty: 'No one is waiting', canCall: current == null),
      if (later.isNotEmpty) _Section('Coming later', later),
      if (done.isNotEmpty) _Section('Done', done),
    ]);

    return PageBody(children: [
      const _Header(),
      const SizedBox(height: 24),
      if (isWide(context))
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 5, child: Column(children: [focus, const SizedBox(height: 24), const _Quick(), const SizedBox(height: 24), const RemindersCard(), const SizedBox(height: 12), const _MoneyToday()])),
          const SizedBox(width: 32),
          Expanded(flex: 6, child: queues),
        ])
      else ...[
        focus,
        const SizedBox(height: 20),
        const _Quick(),
        const SizedBox(height: 24),
        queues,
        const RemindersCard(),
        const SizedBox(height: 12),
        const _MoneyToday(),
      ],
    ]);
  }
}

class _Header extends StatelessWidget {
  const _Header();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final box = BoxDecoration(color: T.surface, border: Border.all(color: T.line), borderRadius: BorderRadius.circular(10));
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Today', style: T.display(34)),
          Text(DateFormat('EEE, d MMM').format(DateTime.now()), style: T.body(15, color: T.inkSoft)),
        ]),
      ),
      Semantics(
        button: true,
        label: 'Change branch',
        child: Press(
          onTap: () => changeBranch(context),
          child: Container(
            height: 46,
            padding: const EdgeInsets.only(left: 12, right: 8),
            decoration: box,
            child: Row(children: [
              const Icon(Icons.storefront_outlined, size: 19, color: T.brand),
              const SizedBox(width: 6),
              Text(s.branch(s.workingBranch).name, style: T.body(15, w: FontWeight.w600)),
              const SizedBox(width: 2),
              const Icon(Icons.expand_more_rounded, size: 20, color: T.inkSoft),
            ]),
          ),
        ),
      ),
      if (isPhone(context)) ...[
        const SizedBox(width: 8),
        const LangButton(),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: 'Log out',
          child: Press(
            onTap: () => logoutFromPhone(context),
            child: Container(width: 46, height: 46, decoration: box, child: const Icon(Icons.logout_rounded, color: T.inkSoft, size: 18)),
          ),
        ),
      ],
    ]);
  }
}

class _Title extends StatelessWidget {
  final String text;
  final int? count;
  const _Title(this.text, {this.count});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Flexible(child: Text(text, style: T.display(18))),
          if (count != null) Text('  $count', style: T.display(18, color: T.inkSoft)),
        ]),
      );
}

/// The one bright thing on the screen: the patient being treated, or the next one.
class FocusCard extends StatelessWidget {
  final Appointment a;
  const FocusCard({super.key, required this.a});

  @override
  Widget build(BuildContext context) {
    final s = context.read<Store>();
    final p = s.patient(a.patientId);
    final here = a.status == ApptStatus.inChair;
    Widget fact(Widget icon, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
          icon,
          const SizedBox(width: 6),
          Text(text, style: T.body(15, color: _onBrand, w: FontWeight.w500)),
        ]);
    final open = Btn('Open record',
        icon: Icons.folder_open_rounded, kind: here ? BtnKind.peach : BtnKind.clear, big: true, expand: true, onTap: () => openPatient(context, p));
    return Rise(
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: T.brand,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Stack(children: [
          Positioned(right: 12, top: 16, child: BigTooth(a.reason, size: 112)),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.only(right: 118),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 104),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.name, style: T.display(30, color: Colors.white)),
                    const SizedBox(height: 8),
                    fact(VisitIcon(a.reason, size: 18, color: _onBrand), a.reason),
                    const SizedBox(height: 4),
                    fact(const Icon(Icons.confirmation_number_outlined, size: 18, color: _onBrand), 'Token ${a.token} · ${p.age} years'),
                    if (p.alerts.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(spacing: 6, runSpacing: 6, children: [for (final al in p.alerts) AlertTag(al)]),
                    ],
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: here
                      ? open
                      : Btn('Call in', icon: Icons.login_rounded, kind: BtnKind.peach, big: true, expand: true, onTap: () => s.setStatus(a, ApptStatus.inChair)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: here
                      ? Btn('Done', icon: Icons.check_rounded, kind: BtnKind.clear, big: true, expand: true, onTap: () {
                          s.setStatus(a, ApptStatus.done);
                          toast(context, '${p.name.split(' ').first} · Done');
                        })
                      : open,
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String? empty;
  final List<Appointment> items;
  final bool canCall;
  const _Section(this.title, this.items, {this.empty, this.canCall = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Title(title, count: items.isEmpty ? null : items.length),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (items.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(empty ?? '', style: T.body(15, color: T.inkSoft))),
              for (final (i, a) in items.indexed) ...[
                if (i > 0) const Divider(height: 1, indent: 60, color: T.line),
                _row(context, a),
              ],
            ]),
          ),
        ]),
      );

  Widget _row(BuildContext context, Appointment a) {
    final s = context.read<Store>();
    final p = s.patient(a.patientId);
    final billed = s.billsOf(p.id).any((b) => sameDay(b.date, a.start));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openPatient(context, p),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          VisitTile(a.reason),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(16, w: FontWeight.w600)),
              Text('${timeOf(a.start)} · ${a.reason}', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(14, color: T.inkSoft)),
              if (p.alerts.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [for (final al in p.alerts) AlertTag(al)]),
              ],
            ]),
          ),
          const SizedBox(width: 12),
          if (canCall)
            Btn('Call in', kind: BtnKind.soft, onTap: () => s.setStatus(a, ApptStatus.inChair))
          else if (a.status == ApptStatus.done && !billed)
            Btn('Make bill', kind: BtnKind.soft, onTap: () => openNewBill(context, patient: p))
          else if (a.status == ApptStatus.done)
            Row(children: [
              const Icon(Icons.check_rounded, size: 18, color: T.good),
              const SizedBox(width: 4),
              Text('Billed', style: T.body(14, color: T.good, w: FontWeight.w600)),
            ])
          else
            const Icon(Icons.chevron_right_rounded, color: T.inkSoft, size: 22),
        ]),
      ),
    );
  }
}

/// Four things the doctor may start from here.
class _Quick extends StatelessWidget {
  const _Quick();
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        IconAction(Icons.search_rounded, 'Find patient', onTap: () => openPatientSearch(context)),
        IconAction(Icons.person_add_alt_1_outlined, 'New patient', onTap: () => openNewPatient(context)),
        IconAction(Icons.event_outlined, 'Book visit', onTap: () => openBooking(context)),
        IconAction(Icons.receipt_long_outlined, 'New bill', onTap: () => openNewBill(context)),
      ]);
}

class _MoneyToday extends StatelessWidget {
  const _MoneyToday();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final bills = s.billsHere(DateTime.now());
    final due = bills.fold(0, (t, b) => t + b.due);
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      onTap: () => openDayClose(context),
      child: Row(children: [
        const IconTile(Icons.currency_rupee_rounded, bg: T.goodSoft, fg: T.good, size: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Collected today', style: T.body(15, w: FontWeight.w600)),
            if (due > 0) Text('${rupee(due)} still to collect', style: T.body(14, color: T.warn)),
          ]),
        ),
        Text(rupee(s.collectedOn(DateTime.now(), branchId: s.workingBranch)), style: T.display(20)),
        const SizedBox(width: 6),
        const Icon(Icons.chevron_right_rounded, color: T.inkSoft, size: 22),
      ]),
    );
  }
}

void changeBranch(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const BranchChooser()));

/// Asked once after the doctor signs in, and again from the branch button.
class BranchChooser extends StatelessWidget {
  const BranchChooser({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final canBack = s.atBranch != null;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Rise(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Align(alignment: Alignment.centerLeft, child: ClinicMark(size: 56)),
                  const SizedBox(height: 20),
                  Text('Which branch are you at?', style: T.display(30)),
                  const SizedBox(height: 6),
                  Text('You will see only the patients of this branch', style: T.body(16, color: T.inkSoft)),
                  const SizedBox(height: 24),
                  for (final b in s.branches) ...[_tile(context, s, b), const SizedBox(height: 12)],
                  if (canBack) Btn('Go back', kind: BtnKind.ghost, big: true, expand: true, onTap: () => Navigator.pop(context)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, Store s, Branch b) {
    final on = s.atBranch == b.id;
    final n = s.appts.where((a) => a.branchId == b.id && a.status == ApptStatus.waiting && sameDay(a.start, DateTime.now())).length;
    return Semantics(
      button: true,
      selected: on,
      child: Press(
        onTap: () {
          final nav = Navigator.of(context);
          s.setAtBranch(b.id);
          if (nav.canPop()) nav.pop();
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: on ? T.brandSoft : T.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: on ? T.brand : T.line, width: on ? 1.5 : 1),
          ),
          child: Row(children: [
            const IconTile(Icons.storefront_outlined, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.name, style: T.body(18, w: FontWeight.w600)),
                Text(b.area, style: T.body(14, color: T.inkSoft)),
              ]),
            ),
            Text(n == 0 ? 'No one waiting' : '$n waiting', style: T.body(14, color: T.inkSoft)),
          ]),
        ),
      ),
    );
  }
}
