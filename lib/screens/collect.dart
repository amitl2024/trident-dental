import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/whatsapp.dart';
import '../theme/tokens.dart';
import '../widgets/ui.dart';
import 'bill_page.dart';
import 'today.dart';

/// Everyone who still owes money, biggest first.
class DuesList extends StatelessWidget {
  const DuesList({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final list = s.dues;
    if (list.isEmpty) return const Empty(Icons.verified_outlined, 'Everyone has paid');
    final total = list.fold(0, (t, x) => t + x.$2.fold(0, (u, b) => u + b.due));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${rupee(total)} from ${list.length} ${list.length == 1 ? 'patient' : 'patients'}', style: T.body(15, w: FontWeight.w600)),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (c, cons) {
        final cols = cons.maxWidth > 700 ? 2 : 1;
        final w = (cons.maxWidth - 12 * (cols - 1)) / cols;
        return Wrap(spacing: 12, runSpacing: 8, children: [for (final (p, bills) in list) SizedBox(width: w, child: _DueCard(p: p, bills: bills))]);
      }),
    ]);
  }
}

class _DueCard extends StatelessWidget {
  final Patient p;
  final List<Bill> bills;
  const _DueCard({required this.p, required this.bills});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final b = s.branch(p.branchId);
    final due = bills.fold(0, (t, x) => t + x.due);
    final sent = s.messaged('due:${p.id}');
    final n = bills.length;
    return Panel(
      padding: const EdgeInsets.all(12),
      onTap: () => n == 1 ? openBill(context, bills.first) : openPatient(context, p),
      child: Column(children: [
        Row(children: [
          Avatar(p, color: b.color, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(16, w: FontWeight.w600)),
              Text(['since ${shortDate(bills.first.date)}', n == 1 ? '1 bill' : '$n bills', if (s.me!.isDoctor && s.branchFilter == null) b.name].join(' · '),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(14, color: T.inkSoft)),
            ]),
          ),
          const SizedBox(width: 8),
          Text(rupee(due), style: T.num(18, color: T.warn)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: Btn(sent ? 'Sent' : 'Remind',
                icon: sent ? Icons.check_rounded : null,
                kind: BtnKind.whatsapp,
                expand: true,
                onTap: () => sendWhatsApp(context, p, WhatsApp.dueText(p, due, b), then: () => s.markMessaged('due:${p.id}'))),
          ),
          const SizedBox(width: 8),
          Expanded(child: Btn('Received', icon: Icons.payments_outlined, kind: BtnKind.soft, expand: true, onTap: () => takePayment(context, bills))),
        ]),
      ]),
    );
  }
}

/// Opens the day's cash, UPI and card totals.
class DayCloseCard extends StatelessWidget {
  const DayCloseCard({super.key});
  @override
  Widget build(BuildContext context) => Panel(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        onTap: () => openDayClose(context),
        child: Row(children: [
          const Icon(Icons.point_of_sale_outlined, size: 24, color: T.brand),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Day closing', style: T.body(15, w: FontWeight.w600)),
              Text('Cash, UPI and card for the day', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(14, color: T.inkSoft)),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: T.inkSoft, size: 22),
        ]),
      );
}

Future<void> openDayClose(BuildContext context) => showPanel(context, title: 'Day closing', width: 520, builder: (c) => const _DayClose());

class _DayClose extends StatefulWidget {
  const _DayClose();
  @override
  State<_DayClose> createState() => _DayCloseState();
}

class _DayCloseState extends State<_DayClose> {
  DateTime day = dayOf(DateTime.now());
  final counted = TextEditingController();

  @override
  void initState() {
    super.initState();
    counted.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    counted.dispose();
    super.dispose();
  }

  void _go(int d) {
    counted.clear();
    setState(() => day = DateTime(day.year, day.month, day.day + d));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final doctor = s.me!.isDoctor;
    final here = doctor ? s.branches : [s.branch(s.workingBranch)];
    final isToday = sameDay(day, DateTime.now());
    int got(PayMode? m) => here.fold(0, (t, b) => t + s.collectedOn(day, branchId: b.id, mode: m));
    final ids = {for (final b in here) b.id};
    final made = s.bills.where((b) => ids.contains(b.branchId) && sameDay(b.date, day)).toList();
    // What today's bills left unpaid when they were made or since, and money that came in for older bills.
    final newDue = made.fold(0, (t, b) => t + b.due);
    final old = s.bills
        .where((b) => ids.contains(b.branchId) && !sameDay(b.date, day))
        .expand((b) => b.payments)
        .where((p) => sameDay(p.at, day))
        .fold(0, (t, p) => t + p.amount);
    final side = isPhone(context) ? 16.0 : 24.0;

    Widget row(String k, String v, {Color tone = T.ink}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Expanded(child: Text(k, style: T.body(15, color: T.inkSoft))),
            Text(v, style: T.num(16, color: tone)),
          ]),
        );

    return ListView(padding: EdgeInsets.fromLTRB(side, 8, side, 24), children: [
      DateStepper(DateFormat('EEEE, d MMMM').format(day), onPrev: () => _go(-1), onNext: isToday ? null : () => _go(1)),
      const SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Collected on this day', style: T.body(15, color: T.inkSoft)),
          Text(rupee(got(null)), style: T.display(48)),
          const SizedBox(height: 16),
          Row(children: [
            for (final (m, icon) in [(PayMode.cash, Icons.payments_outlined), (PayMode.upi, Icons.qr_code_2_rounded), (PayMode.card, Icons.credit_card_rounded)]) ...[
              if (m != PayMode.cash) const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: T.bg, borderRadius: BorderRadius.circular(10)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(icon, size: 20, color: T.brand),
                    const SizedBox(height: 6),
                    Text(modeName(m), style: T.body(14, color: T.inkSoft)),
                    FittedBox(fit: BoxFit.scaleDown, child: Text(rupee(got(m)), style: T.num(18))),
                  ]),
                ),
              ),
            ],
          ]),
          const SizedBox(height: 12),
          row('Bills made', '${made.length}'),
          if (newDue > 0) row('New dues', rupee(newDue), tone: T.warn),
          if (old > 0) row('From old dues', rupee(old)),
        ]),
      ),
      const SizedBox(height: 20),
      if (doctor) ...[
        const Label('Branch by branch'),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(children: [
            for (final (i, b) in here.indexed) ...[
              if (i > 0) const Divider(height: 1, color: T.line),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(b.name, style: T.body(16, w: FontWeight.w600)),
                      Text([for (final m in PayMode.values) '${modeName(m)}: ${rupee(s.collectedOn(day, branchId: b.id, mode: m))}'].join(' · '), style: T.body(13, color: T.inkSoft)),
                      const SizedBox(height: 4),
                      _CloseState(s.closingOf(b.id, day)),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  Text(rupee(s.collectedOn(day, branchId: b.id)), style: T.num(18)),
                ]),
              ),
            ],
          ]),
        ),
      ] else
        _count(s, here.first),
    ]);
  }

  Widget _count(Store s, Branch b) {
    final cash = s.collectedOn(day, branchId: b.id, mode: PayMode.cash);
    final done = s.closingOf(b.id, day);
    final n = int.tryParse(counted.text);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('Cash in the drawer', style: T.body(16, w: FontWeight.w600))),
          _CloseState(done),
        ]),
        const SizedBox(height: 2),
        Text('Count the cash and type it here', style: T.body(14, color: T.inkSoft)),
        const SizedBox(height: 12),
        TextField(
          controller: counted,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: T.num(20),
          decoration: InputDecoration(prefixText: '₹ ', prefixStyle: T.num(20, color: T.inkFaint), hintText: '0'),
        ),
        if (n != null) ...[const SizedBox(height: 8), _Gap(n - cash)],
        const SizedBox(height: 16),
        Btn(done == null ? 'Close the day' : 'Close again', icon: Icons.lock_outline_rounded, big: true, expand: true, onTap: n == null
            ? null
            : () {
                s.closeDay(b.id, day, n);
                counted.clear();
                FocusScope.of(context).unfocus();
                toast(context, 'Day closed');
              }),
      ]),
    );
  }
}

class _CloseState extends StatelessWidget {
  final DayClose? c;
  const _CloseState(this.c);
  @override
  Widget build(BuildContext context) => c == null ? Text('Not closed yet', style: T.body(14, color: T.inkFaint)) : _Gap(c!.gap);
}

class _Gap extends StatelessWidget {
  final int gap;
  const _Gap(this.gap);
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(gap == 0 ? Icons.check_circle_rounded : Icons.error_outline_rounded, size: 16, color: gap == 0 ? T.good : T.danger),
        const SizedBox(width: 4),
        Text(gap == 0 ? 'Cash matches' : (gap < 0 ? '${rupee(-gap)} short' : '${rupee(gap)} extra'), style: T.body(14, color: gap == 0 ? T.good : T.danger, w: FontWeight.w600)),
      ]);
}
