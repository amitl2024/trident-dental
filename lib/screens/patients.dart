import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import '../widgets/ui.dart';
import 'new_patient.dart';
import 'shell.dart';
import 'today.dart';

class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key});
  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  String q = '';
  int filter = 0; // 0 all, 1 new this week, 2 alerts, 3 coming soon

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    var list = s.search(q);
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    if (filter == 1) list = list.where((p) => p.createdAt.isAfter(weekAgo)).toList();
    if (filter == 2) list = list.where((p) => p.alerts.isNotEmpty).toList();
    if (filter == 3) list = list.where((p) => s.nextApptOf(p.id) != null).toList();

    return PageBody(children: [
      PageHead('Patients', sub: '${s.myPatients.length} people in your records', actions: [
        Btn('New patient', icon: Icons.person_add_alt_1_rounded, kind: BtnKind.coral, big: true, onTap: () => openNewPatient(context)),
      ]),
      const SizedBox(height: 22),
      const BranchBar(),
      if (s.me!.isDoctor) const SizedBox(height: 16),
      TextField(
        onChanged: (v) => setState(() => q = v),
        style: T.body(18, w: FontWeight.w600),
        decoration: const InputDecoration(
          hintText: 'Type name or mobile number',
          prefixIcon: Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.search_rounded, size: 26, color: T.inkSoft)),
          contentPadding: EdgeInsets.symmetric(vertical: 20, horizontal: 18),
        ),
      ),
      const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final (i, l, ic) in [
          (0, 'Everyone', Icons.people_alt_outlined),
          (1, 'New this week', Icons.fiber_new_outlined),
          (2, 'Health alert', Icons.warning_amber_rounded),
          (3, 'Has next visit', Icons.event_outlined),
        ])
          Pill(l, icon: ic, on: filter == i, onTap: () => setState(() => filter = i)),
      ]),
      const SizedBox(height: 22),
      if (list.isEmpty)
        const Empty(Icons.person_search_outlined, 'No patient found.\nCheck the spelling or add a new patient.')
      else
        LayoutBuilder(builder: (c, cons) {
          final cols = cons.maxWidth > 980 ? 3 : (cons.maxWidth > 620 ? 2 : 1);
          const gap = 14.0;
          final w = (cons.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [for (final p in list) SizedBox(width: w, child: PatientCard(p: p))],
          );
        }),
    ]);
  }
}

class PatientCard extends StatelessWidget {
  final Patient p;
  const PatientCard({super.key, required this.p});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final b = s.branch(p.branchId);
    final visits = s.visitsOf(p.id);
    final next = s.nextApptOf(p.id);
    return Panel(
      padding: const EdgeInsets.all(18),
      onTap: () => openPatient(context, p),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Avatar(p, color: b.color, size: 50),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(17, w: FontWeight.w800)),
              const SizedBox(height: 2),
              Text('${p.age} yrs  ·  ${p.phone}', style: T.num(14, color: T.inkSoft, w: FontWeight.w500)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Wrap(spacing: 6, runSpacing: 6, children: [
          if (s.me!.isDoctor) BranchTag(b),
          for (final a in p.alerts) AlertTag(a),
        ]),
        const SizedBox(height: 12),
        Container(height: 1, color: T.line),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: _mini('Last visit', visits.isEmpty ? 'First time' : shortDate(visits.first.date)),
          ),
          Expanded(
            child: _mini('Next visit', next == null ? '—' : shortDate(next.start), color: next == null ? T.inkFaint : T.teal),
          ),
        ]),
      ]),
    );
  }

  Widget _mini(String k, String v, {Color color = T.ink}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(k, style: T.body(12.5, color: T.inkFaint, w: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(v, style: T.body(15, color: color, w: FontWeight.w700)),
      ]);
}

/// Quick search used from Today and booking.
Future<Patient?> openPatientSearch(BuildContext context, {bool pickOnly = false}) async {
  final p = await showPanel<Patient>(
    context,
    title: pickOnly ? 'Choose patient' : 'Find patient',
    builder: (c) => _SearchBody(outer: context),
  );
  if (p != null && !pickOnly && context.mounted) openPatient(context, p);
  return p;
}

class _SearchBody extends StatefulWidget {
  final BuildContext outer;
  const _SearchBody({required this.outer});
  @override
  State<_SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends State<_SearchBody> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final list = s.search(q).take(40).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 6, 24, 12),
        child: TextField(
          autofocus: true,
          onChanged: (v) => setState(() => q = v),
          style: T.body(18, w: FontWeight.w600),
          decoration: const InputDecoration(hintText: 'Name or mobile', prefixIcon: Icon(Icons.search_rounded, size: 26)),
        ),
      ),
      Expanded(
        child: list.isEmpty
            ? ListView(children: [
                const Empty(Icons.person_search_outlined, 'No patient found'),
                Center(
                  child: Btn('Add as new patient', icon: Icons.person_add_alt_1_rounded, kind: BtnKind.coral, onTap: () {
                    Navigator.pop(context);
                    openNewPatient(widget.outer, name: q);
                  }),
                ),
              ])
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (c, i) {
                  final p = list[i];
                  final b = s.branch(p.branchId);
                  return Press(
                    scale: 0.985,
                    onTap: () => Navigator.pop(context, p),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: T.line)),
                      child: Row(children: [
                        Avatar(p, color: b.color, size: 44),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(p.name, style: T.body(16, w: FontWeight.w800)),
                            Text('${p.age} yrs  ·  ${p.phone}', style: T.body(13.5, color: T.inkSoft)),
                          ]),
                        ),
                        if (s.me!.isDoctor) BranchTag(b),
                        const SizedBox(width: 6),
                        const Icon(Icons.chevron_right_rounded, color: T.inkFaint),
                      ]),
                    ),
                  );
                },
              ),
      ),
    ]);
  }
}
