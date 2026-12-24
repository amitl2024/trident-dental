import 'package:flutter/material.dart' hide Text;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../data/lang.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/whatsapp.dart';
import '../theme/tokens.dart';
import '../widgets/ui.dart';
import 'calendar.dart';
import 'today.dart';

/// On Today: how many people are waiting for a message.
class RemindersCard extends StatelessWidget {
  const RemindersCard({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final next = s.toRemind.where((a) => a.reminder == Reminder.scheduled).length;
    final missed = s.missed.where((a) => !s.messaged('missed:${a.id}')).length;
    final overdue = s.overdue.where((x) => !s.messaged('recall:${x.$1.id}')).length;
    final parts = [
      if (next > 0) '$next ${s.nextWorkingDay.weekday == DateTime.monday && DateTime.now().weekday == DateTime.saturday ? 'on Monday' : 'tomorrow'}',
      if (missed > 0) '$missed missed',
      if (overdue > 0) '$overdue overdue',
    ];
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      onTap: () => openReminders(context),
      child: Row(children: [
        Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: T.waSoft, borderRadius: BorderRadius.circular(14)),
          child: const WaIcon(size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Messages to send', style: T.body(15, w: FontWeight.w600)),
            Text(parts.isEmpty ? 'All messages sent' : parts.join(' · '), maxLines: 2, overflow: TextOverflow.ellipsis, style: T.body(14, color: T.inkSoft)),
          ]),
        ),
        if (parts.isNotEmpty) Text('${next + missed + overdue}', style: T.display(20)),
        const SizedBox(width: 6),
        const Icon(Icons.chevron_right_rounded, color: T.inkSoft, size: 22),
      ]),
    );
  }
}

Future<void> openReminders(BuildContext context) => showPanel(context, title: 'Reminders', width: 560, builder: (c) => const _Reminders());

class _Reminders extends StatefulWidget {
  const _Reminders();
  @override
  State<_Reminders> createState() => _RemindersState();
}

class _RemindersState extends State<_Reminders> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final b = s.branch(s.workingBranch);
    final next = s.toRemind, missed = s.missed, overdue = s.overdue;
    final monday = s.nextWorkingDay.difference(dayOf(DateTime.now())).inHours > 30;
    final side = isPhone(context) ? 16.0 : 24.0;
    final (String head, String empty, List<Widget> rows) = switch (tab) {
      0 => (
          'Visits on ${DateFormat('EEEE, d MMM').format(s.nextWorkingDay)}',
          'No visits to remind about',
          [
            for (final a in next)
              _Person(
                p: s.patient(a.patientId),
                sub: '${timeOf(a.start)} · ${a.reason}',
                sent: a.reminder == Reminder.sent,
                onSend: () {
                  final p = s.patient(a.patientId);
                  sendWhatsApp(context, p, WhatsApp.reminderText(p, a, b), then: () => s.markReminded(a));
                },
              ),
          ]
        ),
      1 => (
          'Booked but did not come',
          'No one missed a visit',
          [
            for (final a in missed)
              _Person(
                p: s.patient(a.patientId),
                sub: 'Missed ${shortDate(a.start)} · ${a.reason}',
                sent: s.messaged('missed:${a.id}'),
                book: true,
                onSend: () {
                  final p = s.patient(a.patientId);
                  sendWhatsApp(context, p, WhatsApp.missedText(p, a, b), then: () => s.markMessaged('missed:${a.id}'));
                },
              ),
          ]
        ),
      _ => (
          'Not seen for 6 months or more',
          'No one is overdue',
          [
            for (final (p, last) in overdue)
              _Person(
                p: p,
                sub: 'Last visit ${dateOf(last)}',
                sent: s.messaged('recall:${p.id}'),
                book: true,
                onSend: () => sendWhatsApp(context, p, WhatsApp.recallText(p, b), then: () => s.markMessaged('recall:${p.id}')),
              ),
          ]
        ),
    };
    return ListView(padding: EdgeInsets.fromLTRB(side, 8, side, 24), children: [
      Segmented(
        labels: ['${monday ? 'Monday' : 'Tomorrow'} (${next.length})', 'Missed (${missed.length})', 'Overdue (${overdue.length})'],
        index: tab,
        onTap: (i) => setState(() => tab = i),
      ),
      const SizedBox(height: 16),
      Text(head, style: T.body(16, w: FontWeight.w600)),
      const SizedBox(height: 2),
      Text('Tap WhatsApp to open the message, then press Send', style: T.body(14, color: T.inkSoft)),
      const SizedBox(height: 12),
      if (rows.isEmpty) Empty(Icons.done_all_rounded, empty),
      for (final r in rows) Padding(padding: const EdgeInsets.only(bottom: 8), child: r),
    ]);
  }
}

class _Person extends StatelessWidget {
  final Patient p;
  final String sub;
  final bool sent, book;
  final VoidCallback onSend;
  const _Person({required this.p, required this.sub, required this.sent, required this.onSend, this.book = false});
  @override
  Widget build(BuildContext context) => Panel(
        padding: const EdgeInsets.all(12),
        onTap: () => openPatient(context, p),
        child: Column(children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(16, w: FontWeight.w600)),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(14, color: T.inkSoft)),
              ]),
            ),
            const SizedBox(width: 8),
            if (sent) ...[
              const Icon(Icons.check_rounded, size: 18, color: T.good),
              const SizedBox(width: 4),
              Text('Sent', style: T.body(14, color: T.good, w: FontWeight.w600)),
            ],
            if (book) ...[const SizedBox(width: 8), IconButton(
                tooltip: tr('Call'),
                icon: const Icon(Icons.call_outlined, size: 20, color: T.brand),
                style: IconButton.styleFrom(fixedSize: const Size(44, 44), side: const BorderSide(color: T.line), backgroundColor: T.surface),
                onPressed: () => WhatsApp.call(p.phone),
              )],
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: Btn('WhatsApp', kind: BtnKind.whatsapp, expand: true, onTap: onSend)),
            const SizedBox(width: 8),
            if (book)
              Expanded(child: Btn('Book visit', kind: BtnKind.ghost, expand: true, onTap: () => openBooking(context, patient: p)))
            else
              Expanded(child: Btn('Call', icon: Icons.call_outlined, kind: BtnKind.ghost, expand: true, onTap: () => WhatsApp.call(p.phone))),
          ]),
        ]),
      );
}
