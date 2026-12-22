import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/printer.dart';
import '../services/whatsapp.dart';
import '../theme/tokens.dart';
import '../widgets/camera.dart';
import '../widgets/ui.dart';
import '../widgets/xray_zone.dart';
import 'calendar.dart';
import 'money.dart';
import 'visit_composer.dart';

class PatientProfile extends StatefulWidget {
  final String patientId;
  const PatientProfile({super.key, required this.patientId});
  @override
  State<PatientProfile> createState() => _PatientProfileState();
}

class _PatientProfileState extends State<PatientProfile> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final p = s.patient(widget.patientId);
    final b = s.branch(p.branchId);
        final phone = isPhone(context);
    final doctor = s.me!.isDoctor;

    // Reception sees papers and bills only; medical history is for the doctor.
    final tabs = <(String, IconData, Widget Function())>[
      if (doctor) ('History', Icons.history_rounded, () => _History(p: p)),
      if (doctor) ('X-rays', Icons.image_outlined, () => _Xrays(p: p)),
      ('Papers', Icons.folder_outlined, () => _Papers(p: p)),
      ('Bills', Icons.receipt_long_outlined, () => _Bills(p: p)),
    ];
    if (tab >= tabs.length) tab = 0;

    final actions = Wrap(spacing: 8, runSpacing: 8, children: [
      if (doctor) Btn('Write visit note', icon: Icons.edit_note_rounded, kind: BtnKind.teal, onTap: () => openVisitComposer(context, p)),
      Btn('Book visit', icon: Icons.event_outlined, kind: doctor ? BtnKind.ghost : BtnKind.teal, onTap: () => openBooking(context, patient: p)),
      Btn('Make bill', icon: Icons.receipt_long_outlined, kind: BtnKind.ghost, onTap: () => openNewBill(context, patient: p)),
    ]);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(phone ? 16 : 32, 16, phone ? 16 : 32, 64),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1240),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Press(
                      onTap: () => Navigator.pop(context),
                      child: Row(children: [
                        const Icon(Icons.arrow_back_rounded, size: 18, color: T.inkSoft),
                        const SizedBox(width: 8),
                        Text('Patients', style: T.body(14, color: T.inkSoft)),
                      ]),
                    ),
                    const Spacer(),
                    Btn(phone ? 'Case paper' : 'Print case paper', icon: Icons.print_outlined, kind: BtnKind.ghost, onTap: () => Printer.casePaper(p, s.visitsOf(p.id), b)),
                  ]),
                  const SizedBox(height: 16),
                  _Header(p: p),
                  const SizedBox(height: 24),
                  if (phone) ...[
                    Segmented(labels: [for (final t in tabs) t.$1], index: tab, onTap: (i) => setState(() => tab = i)),
                    const SizedBox(height: 14),
                    actions,
                  ] else ...[
                    Wrap(
                      spacing: 16,
                      runSpacing: 12,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        _Tabs(tabs: [for (final t in tabs) (t.$1, t.$2)], index: tab, onTap: (i) => setState(() => tab = i)),
                        actions,
                      ],
                    ),
                    Container(height: 1, color: T.line),
                  ],
                  const SizedBox(height: 20),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: KeyedSubtree(key: ValueKey(tab), child: tabs[tab].$3()),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Case-file header: who, how to reach them, what to be careful about, what's next.
class _Header extends StatelessWidget {
  final Patient p;
  const _Header({required this.p});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final b = s.branch(p.branchId);
    final next = s.nextApptOf(p.id);
    final visits = s.visitsOf(p.id);
    final g = switch (p.gender) { Gender.male => 'Male', Gender.female => 'Female', Gender.other => 'Other' };
    final phone = isPhone(context);

    Widget col(String k, Widget v) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: T.body(12.5, color: T.inkFaint)),
          const SizedBox(height: 4),
          v,
        ]);

    final who = Row(children: [
      Avatar(p, color: b.color, size: 56),
      const SizedBox(width: 16),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.name, style: T.display(phone ? 24 : 28)),
          const SizedBox(height: 4),
          Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text('$g  ·  ${p.age} years', style: T.body(14, color: T.inkSoft)),
            Text(p.code, style: T.num(13, color: T.inkFaint)),
            BranchTag(b),
          ]),
        ]),
      ),
    ]);

    final cells = <Widget>[
      col('Mobile', Row(mainAxisSize: MainAxisSize.min, children: [
        Text(p.phone, style: T.num(15)),
        const SizedBox(width: 8),
        _RoundIcon(Icons.call_outlined, () => WhatsApp.call(p.phone), 'Call'),
        const SizedBox(width: 4),
        _RoundIcon(Icons.chat_outlined, () => WhatsApp.open(p.phone, 'Namaskar ${p.name.split(' ').first}, '), 'WhatsApp'),
      ])),
      col(
        'Health',
        p.alerts.isEmpty
            ? Text('Nothing told', style: T.body(15, color: T.inkSoft))
            : Wrap(spacing: 6, runSpacing: 6, children: [for (final a in p.alerts) AlertTag(a)]),
      ),
      col('Visits', Text('${visits.length}  ·  since ${DateFormat('MMM yyyy').format(p.createdAt)}', style: T.body(15))),
      col(
        'Next visit',
        Row(mainAxisSize: MainAxisSize.min, children: [
          Text(next == null ? 'Not booked' : DateFormat('EEE d MMM, h:mm a').format(next.start),
              style: T.body(15, color: next == null ? T.inkFaint : T.ink, w: next == null ? FontWeight.w400 : FontWeight.w600)),
          if (next != null && next.reminder == Reminder.scheduled) ...[
            const SizedBox(width: 6),
            const Tooltip(message: 'WhatsApp reminder set', child: Icon(Icons.notifications_none_rounded, size: 16, color: T.inkFaint)),
          ],
        ]),
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: T.line)),
      child: LayoutBuilder(builder: (c, cons) {
        if (cons.maxWidth < 860) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            who,
            const SizedBox(height: 16),
            Container(height: 1, color: T.line),
            const SizedBox(height: 16),
            Wrap(spacing: 24, runSpacing: 16, children: [for (final x in cells) SizedBox(width: phone ? cons.maxWidth : (cons.maxWidth - 24) / 2, child: x)]),
          ]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          SizedBox(width: 330, child: who),
          for (final x in cells) ...[
            Container(width: 1, height: 44, color: T.line, margin: const EdgeInsets.symmetric(horizontal: 20)),
            Expanded(child: x),
          ],
        ]);
      }),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String tip;
  const _RoundIcon(this.icon, this.onTap, this.tip);
  @override
  Widget build(BuildContext context) => Tooltip(
        message: tip,
        child: Press(
          onTap: onTap,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(border: Border.all(color: T.line), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 16, color: T.inkSoft),
          ),
        ),
      );
}

class _Tabs extends StatelessWidget {
  final List<(String, IconData)> tabs;
  final int index;
  final ValueChanged<int> onTap;
  const _Tabs({required this.tabs, required this.index, required this.onTap});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var i = 0; i < tabs.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: GestureDetector(
                onTap: () => onTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: i == index ? T.ink : Colors.transparent, width: 2)),
                  ),
                  child: Row(children: [
                    Icon(tabs[i].$2, size: 18, color: i == index ? T.ink : T.inkFaint),
                    const SizedBox(width: 8),
                    Text(tabs[i].$1, style: T.body(14.5, color: i == index ? T.ink : T.inkSoft, w: i == index ? FontWeight.w600 : FontWeight.w400)),
                  ]),
                ),
              ),
            ),
        ]),
      );
}

class _History extends StatelessWidget {
  final Patient p;
  const _History({required this.p});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final visits = s.visitsOf(p.id);
    if (visits.isEmpty) return const Empty(Icons.history_rounded, 'No visits yet.\nThe doctor\'s notes will appear here.');
    return Column(children: [
      for (var i = 0; i < visits.length; i++) _VisitEntry(v: visits[i], p: p, last: i == visits.length - 1),
    ]);
  }
}

/// A timeline entry: date stub on the left, the visit card on the right.
class _VisitEntry extends StatelessWidget {
  final Visit v;
  final Patient p;
  final bool last;
  const _VisitEntry({required this.v, required this.p, required this.last});
  @override
  Widget build(BuildContext context) {
    final s = context.read<Store>();
    final phone = isPhone(context);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: phone ? 54 : 70,
          child: Column(children: [
            Text(DateFormat('d').format(v.date), style: T.display(phone ? 26 : 30)),
            Text(DateFormat('MMM').format(v.date), style: T.body(12, color: T.inkFaint)),
            Text(DateFormat('yyyy').format(v.date), style: T.body(11.5, color: T.inkFaint, w: FontWeight.w600)),
            const SizedBox(height: 8),
            if (!last) Expanded(child: Container(width: 2, color: T.line)),
          ]),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Panel(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  for (final t in v.treatments)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(color: T.tealSoft, borderRadius: BorderRadius.circular(6)),
                      child: Text(t, style: T.body(13.5, color: T.teal, w: FontWeight.w800)),
                    ),
                  if (v.teeth.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(color: T.sunk, borderRadius: BorderRadius.circular(6)),
                      child: Text('Tooth ${v.teeth.join(', ')}', style: T.body(13.5, color: T.inkSoft, w: FontWeight.w700)),
                    ),
                  Text(timeOf(v.date), style: T.body(13, color: T.inkFaint, w: FontWeight.w600)),
                ]),
                if (v.note.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(v.note, style: T.body(16, w: FontWeight.w500, height: 1.5)),
                ],
                if (v.xrays.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [for (final x in v.xrays) XrayThumb(x.bytes, size: 84, label: x.label)]),
                ],
                if (v.rx.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: T.bg, borderRadius: BorderRadius.circular(12)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text('Rx', style: T.display(20, color: T.teal)),
                        const Spacer(),
                        Press(
                          onTap: () => Printer.prescription(p, v, s.branch(v.branchId)),
                          child: Row(children: [
                            const Icon(Icons.print_outlined, size: 18, color: T.teal),
                            const SizedBox(width: 6),
                            Text('Print', style: T.body(14, color: T.teal, w: FontWeight.w800)),
                          ]),
                        ),
                      ]),
                      const SizedBox(height: 6),
                      for (final r in v.rx)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(children: [
                            Expanded(child: Text(r.medicine, style: T.body(15, w: FontWeight.w700))),
                            Text('${r.dose}  ·  ${r.when}  ·  ${r.days}d', style: T.body(13.5, color: T.inkSoft, w: FontWeight.w600)),
                          ]),
                        ),
                      if (v.advice.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(v.advice, style: T.body(13.5, color: T.inkSoft)),
                      ],
                    ]),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Xrays extends StatelessWidget {
  final Patient p;
  const _Xrays({required this.p});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final all = [for (final v in s.visitsOf(p.id)) ...v.xrays];
    void add(Uint8List bytes) {
      final today = s.visitsOf(p.id).where((v) => sameDay(v.date, DateTime.now())).toList();
      final x = Xray(id: newId(), bytes: bytes, label: 'X-ray ${shortDate(DateTime.now())}', addedAt: DateTime.now());
      if (today.isNotEmpty) {
        today.first.xrays.add(x);
        s.touch();
      } else {
        s.addVisit(Visit(id: newId(), patientId: p.id, branchId: p.branchId, date: DateTime.now(), treatments: ['X-ray'], xrays: [x]));
      }
      toast(context, 'X-ray added to today\'s visit');
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      XrayDrop(onImage: add),
      const SizedBox(height: 20),
      if (all.isEmpty)
        const Empty(Icons.image_not_supported_outlined, 'No X-rays yet')
      else
        Wrap(spacing: 12, runSpacing: 12, children: [
          for (final x in all)
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              XrayThumb(x.bytes, size: 150, label: x.label),
              const SizedBox(height: 6),
              Text(dateOf(x.addedAt), style: T.body(13, color: T.inkSoft, w: FontWeight.w600)),
            ]),
        ]),
    ]);
  }
}

class _Papers extends StatelessWidget {
  final Patient p;
  const _Papers({required this.p});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Panel(
        child: Row(children: [
          Container(
            width: 150,
            height: 76,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: T.line)),
            clipBehavior: Clip.antiAlias,
            child: p.signature == null
                ? Center(child: Text('Signed on paper', style: T.body(13, color: T.inkFaint)))
                : Image.memory(p.signature!, fit: BoxFit.contain),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.verified_rounded, color: T.good, size: 20),
                const SizedBox(width: 6),
                Text('Consent signed', style: T.body(16, w: FontWeight.w800)),
              ]),
              const SizedBox(height: 4),
              Text(p.consentAt == null ? '' : dateOf(p.consentAt!), style: T.body(14, color: T.inkSoft)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      for (final d in p.docs)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Panel(
            padding: const EdgeInsets.all(12),
            onTap: d.isImage && d.bytes != null ? () => viewImage(context, d.bytes!, label: d.kind) : null,
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: d.isImage && d.bytes != null
                      ? Image.memory(d.bytes!, fit: BoxFit.cover)
                      : Container(color: T.sunk, child: const Icon(Icons.picture_as_pdf_outlined, color: T.inkSoft)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(d.kind, style: T.body(16, w: FontWeight.w800)),
                  Text('${d.name}  ·  ${shortDate(d.addedAt)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(13.5, color: T.inkSoft)),
                ]),
              ),
            ]),
          ),
        ),
      if (p.docs.isEmpty) const Empty(Icons.folder_open_outlined, 'No papers uploaded'),
      Wrap(spacing: 10, runSpacing: 10, children: [
        Btn('Take photo', icon: Icons.photo_camera_outlined, onTap: () async {
          final bytes = await takePhoto(context, title: 'Photo of the paper');
          if (bytes == null) return;
          p.docs.add(Doc(id: newId(), kind: 'Paper', name: photoName(), bytes: bytes, addedAt: DateTime.now()));
          s.touch();
        }),
        Btn('Upload paper', icon: Icons.upload_file_rounded, kind: BtnKind.ghost, onTap: () async {
          final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf']);
          if (files.isEmpty) return;
          final f = files.first;
          p.docs.add(Doc(id: newId(), kind: 'Paper', name: f.name, bytes: await f.readAsBytes(), addedAt: DateTime.now()));
          s.touch();
        }),
      ]),
    ]);
  }
}

class _Bills extends StatelessWidget {
  final Patient p;
  const _Bills({required this.p});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final bills = s.billsOf(p.id);
    if (bills.isEmpty) return const Empty(Icons.receipt_long_outlined, 'No bills yet');
    final due = bills.fold(0, (t, b) => t + b.due);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (due > 0)
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: T.coralSoft, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            const Icon(Icons.account_balance_wallet_outlined, color: T.coral),
            const SizedBox(width: 10),
            Expanded(child: Text('Still to pay', style: T.body(16, color: T.coral, w: FontWeight.w800))),
            Text(rupee(due), style: T.num(20, color: T.coral)),
          ]),
        ),
      for (final b in bills) Padding(padding: const EdgeInsets.only(bottom: 10), child: BillTile(b: b, showPatient: false)),
    ]);
  }
}
