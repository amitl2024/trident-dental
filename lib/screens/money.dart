import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import '../widgets/ui.dart';
import 'patients.dart';
import 'shell.dart';

class MoneyScreen extends StatefulWidget {
  const MoneyScreen({super.key});
  @override
  State<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends State<MoneyScreen> {
  int tab = 0;
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    if (!s.me!.isDoctor) return const _DeskBilling();
    return PageBody(children: [
      PageHead('Money', sub: 'Only you can see this page', actions: [
        if (tab == 2)
          Btn('Add expense', icon: Icons.add_rounded, kind: BtnKind.coral, big: true, onTap: () => openNewExpense(context))
        else
          Btn('New bill', icon: Icons.receipt_long_rounded, kind: BtnKind.coral, big: true, onTap: () => openNewBill(context)),
      ]),
      const SizedBox(height: 22),
      const BranchBar(),
      const SizedBox(height: 16),
      Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
        _TabRow(labels: const ['Overview', 'Bills', 'Expenses'], index: tab, onTap: (i) => setState(() => tab = i)),
        _MonthPicker(month: month, onChange: (m) => setState(() => month = m)),
      ]),
      const SizedBox(height: 22),
      switch (tab) {
        0 => _Overview(month: month),
        1 => _BillList(month: month),
        _ => _Expenses(month: month),
      },
    ]);
  }
}

class _TabRow extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onTap;
  const _TabRow({required this.labels, required this.index, required this.onTap});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: T.sunk, borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < labels.length; i++)
            Press(
              onTap: () => onTap(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(color: i == index ? T.surface : Colors.transparent, borderRadius: BorderRadius.circular(12), boxShadow: i == index ? T.lift : null),
                child: Text(labels[i], style: T.body(14.5, color: i == index ? T.ink : T.inkSoft, w: FontWeight.w800)),
              ),
            ),
        ]),
      );
}

class _MonthPicker extends StatelessWidget {
  final DateTime month;
  final ValueChanged<DateTime> onChange;
  const _MonthPicker({required this.month, required this.onChange});
  @override
  Widget build(BuildContext context) {
    final isNow = month.year == DateTime.now().year && month.month == DateTime.now().month;
    Widget arrow(IconData i, VoidCallback? f) => Press(
          onTap: f,
          child: Container(width: 40, height: 40, decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: T.line)), child: Icon(i)),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      arrow(Icons.chevron_left_rounded, () => onChange(DateTime(month.year, month.month - 1))),
      SizedBox(width: 150, child: Text(DateFormat('MMMM yyyy').format(month), textAlign: TextAlign.center, style: T.display(19))),
      arrow(Icons.chevron_right_rounded, isNow ? null : () => onChange(DateTime(month.year, month.month + 1))),
    ]);
  }
}

class _Overview extends StatelessWidget {
  final DateTime month;
  const _Overview({required this.month});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final to = DateTime(month.year, month.month + 1);
    final bills = s.billsBetween(month, to);
    final exps = s.expensesBetween(month, to);
    final inMoney = bills.fold(0, (t, b) => t + b.paid);
    final due = bills.fold(0, (t, b) => t + b.due);
    final out = exps.fold(0, (t, e) => t + e.amount);
    final left = inMoney - out;
    final phone = isPhone(context);

    final hero = Container(
      padding: EdgeInsets.all(phone ? 20 : 28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF00736C), T.teal]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x33005F59), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('This month net', style: T.body(13.5, color: Colors.white.withValues(alpha: 0.8), w: FontWeight.w600)),
        const SizedBox(height: 10),
        CountUp(left, format: rupee, style: T.display(phone ? 40 : 56, color: left >= 0 ? Colors.white : const Color(0xFFFFC9C0))),
        const SizedBox(height: 22),
        _SplitBar(a: inMoney, b: out),
        const SizedBox(height: 14),
        Wrap(spacing: 22, runSpacing: 10, children: [
          _Legend(color: const Color(0xFFA7E8DD), label: 'Collected', value: rupee(inMoney)),
          _Legend(color: Colors.white.withValues(alpha: 0.35), label: 'Expenses', value: rupee(out)),
        ]),
      ]),
    );

    final dueCard = Panel(
      onTap: () {},
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 40, height: 40, decoration: BoxDecoration(color: T.sunk, borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.hourglass_bottom_rounded, size: 18, color: T.inkSoft)),
          const Spacer(),
          Text('${bills.where((b) => b.due > 0).length} bills', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
        ]),
        const SizedBox(height: 18),
        Text('Patients still owe', style: T.body(15, color: T.inkSoft, w: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(rupee(due), style: T.display(34, color: due > 0 ? T.coral : T.ink)),
        const SizedBox(height: 14),
        Text('Visits billed: ${bills.length}', style: T.body(14, color: T.inkSoft)),
      ]),
    );

    // per-branch
    final per = [
      for (final b in s.branches.where((b) => s.branchFilter == null || s.branchFilter == b.id))
        (
          b,
          bills.where((x) => x.branchId == b.id).fold(0, (t, x) => t + x.paid),
          exps.where((x) => x.branchId == b.id).fold(0, (t, x) => t + x.amount),
        )
    ];
    final maxV = per.fold(1, (m, e) => [m, e.$2, e.$3].reduce((a, b) => a > b ? a : b));

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (isWide(context))
        IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(flex: 2, child: hero), const SizedBox(width: 18), Expanded(child: dueCard)]))
      else ...[hero, const SizedBox(height: 14), dueCard],
      const SizedBox(height: 30),
      const Label('Branch by branch'),
      Panel(
        child: Column(children: [
          for (final (b, inn, out) in per)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 12, height: 12, decoration: BoxDecoration(color: b.color, borderRadius: BorderRadius.circular(4))),
                  const SizedBox(width: 10),
                  Expanded(child: Text(b.name, style: T.body(17, w: FontWeight.w800))),
                  Text(rupee(inn - out), style: T.num(18, color: inn - out >= 0 ? T.good : T.danger)),
                ]),
                const SizedBox(height: 10),
                _Bar(value: inn, max: maxV, color: b.color, label: 'In  ${rupee(inn)}'),
                const SizedBox(height: 6),
                _Bar(value: out, max: maxV, color: T.inkFaint, label: 'Out  ${rupee(out)}'),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

class _SplitBar extends StatelessWidget {
  final int a, b;
  const _SplitBar({required this.a, required this.b});
  @override
  Widget build(BuildContext context) {
    final total = (a + b) == 0 ? 1 : a + b;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 14,
        child: Row(children: [
          Expanded(flex: (a * 1000 / total).round().clamp(1, 1000), child: Container(color: const Color(0xFFA7E8DD))),
          const SizedBox(width: 3),
          Expanded(flex: (b * 1000 / total).round().clamp(1, 1000), child: Container(color: Colors.white.withValues(alpha: 0.35))),
        ]),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label, value;
  const _Legend({required this.color, required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text('$label  ', style: T.body(14, color: Colors.white.withValues(alpha: 0.6))),
        Text(value, style: T.num(16, color: Colors.white)),
      ]);
}

class _Bar extends StatelessWidget {
  final int value, max;
  final Color color;
  final String label;
  const _Bar({required this.value, required this.max, required this.color, required this.label});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (c, cons) {
        final w = (cons.maxWidth * 0.72) * (value / max);
        return Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic,
            width: w < 4 ? 4 : w,
            height: 12,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
          ),
          const SizedBox(width: 10),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: T.body(13.5, color: T.inkSoft, w: FontWeight.w700))),
        ]);
      });
}

class _BillList extends StatefulWidget {
  final DateTime month;
  const _BillList({required this.month});
  @override
  State<_BillList> createState() => _BillListState();
}

class _BillListState extends State<_BillList> {
  bool onlyDue = false;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    var bills = s.billsBetween(widget.month, DateTime(widget.month.year, widget.month.month + 1));
    if (onlyDue) bills = bills.where((b) => b.due > 0).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(spacing: 8, children: [
        Pill('All bills', on: !onlyDue, onTap: () => setState(() => onlyDue = false)),
        Pill('Not fully paid', icon: Icons.hourglass_bottom_rounded, color: T.coral, on: onlyDue, onTap: () => setState(() => onlyDue = true)),
      ]),
      const SizedBox(height: 16),
      if (bills.isEmpty) const Empty(Icons.receipt_long_outlined, 'No bills'),
      for (final b in bills) Padding(padding: const EdgeInsets.only(bottom: 10), child: BillTile(b: b)),
    ]);
  }
}

class BillTile extends StatelessWidget {
  final Bill b;
  final bool showPatient;
  const BillTile({super.key, required this.b, this.showPatient = true});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final p = s.patient(b.patientId);
    final br = s.branch(b.branchId);
    final mode = switch (b.mode) { PayMode.cash => 'Cash', PayMode.upi => 'UPI', PayMode.card => 'Card' };
    return Panel(
      padding: const EdgeInsets.all(16),
      onTap: b.due > 0 ? () => _collect(context, b) : null,
      child: Row(children: [
        Container(
          width: 52,
          height: 56,
          decoration: BoxDecoration(color: T.bg, borderRadius: BorderRadius.circular(10)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('${b.date.day}', style: T.display(20)),
            Text(DateFormat('MMM').format(b.date), style: T.body(11, color: T.inkFaint)),
          ]),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(showPatient ? p.name : b.items.map((i) => i.name).join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(16, w: FontWeight.w800)),
            const SizedBox(height: 3),
            Text(showPatient ? b.items.map((i) => i.name).join(', ') : '$mode · ${timeOf(b.date)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(13.5, color: T.inkSoft)),
            if (showPatient && s.me!.isDoctor && s.branchFilter == null) ...[const SizedBox(height: 6), BranchTag(br)],
          ]),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(rupee(b.total), style: T.num(18)),
          const SizedBox(height: 4),
          b.due > 0
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: T.coralSoft, borderRadius: BorderRadius.circular(6)),
                  child: Text('Due ${rupee(b.due)}', style: T.body(12.5, color: T.coral, w: FontWeight.w800)),
                )
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.check_circle_rounded, size: 15, color: T.good),
                  const SizedBox(width: 4),
                  Text('Paid · $mode', style: T.body(12.5, color: T.good, w: FontWeight.w800)),
                ]),
        ]),
      ]),
    );
  }
}

void _collect(BuildContext context, Bill b) {
  final s = context.read<Store>();
  var mode = PayMode.cash;
  showPanel(context, title: 'Take payment', width: 460, builder: (c) {
    return StatefulBuilder(builder: (c, set) {
      return ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
        Text(s.patient(b.patientId).name, style: T.body(17, w: FontWeight.w800)),
        const SizedBox(height: 18),
        Text('Still to pay', style: T.body(15, color: T.inkSoft)),
        Text(rupee(b.due), style: T.display(48, color: T.coral)),
        const SizedBox(height: 22),
        _ModePicker(mode: mode, onChange: (m) => set(() => mode = m)),
        const SizedBox(height: 24),
        Btn('Received ${rupee(b.due)}', icon: Icons.check_rounded, kind: BtnKind.coral, big: true, expand: true, onTap: () {
          s.collect(b, b.due, mode);
          Navigator.pop(c);
          toast(context, 'Payment saved');
        }),
      ]);
    });
  });
}

class _ModePicker extends StatelessWidget {
  final PayMode mode;
  final ValueChanged<PayMode> onChange;
  const _ModePicker({required this.mode, required this.onChange});
  @override
  Widget build(BuildContext context) => Row(children: [
        for (final (m, l, i) in [(PayMode.cash, 'Cash', Icons.payments_outlined), (PayMode.upi, 'UPI', Icons.qr_code_2_rounded), (PayMode.card, 'Card', Icons.credit_card_rounded)]) ...[
          Expanded(
            child: Press(
              onTap: () => onChange(m),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 76,
                decoration: BoxDecoration(
                  color: mode == m ? T.teal : T.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: mode == m ? T.teal : T.line, width: 1.3),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(i, color: mode == m ? Colors.white : T.inkSoft, size: 26),
                  const SizedBox(height: 4),
                  Text(l, style: T.body(15, color: mode == m ? Colors.white : T.ink, w: FontWeight.w800)),
                ]),
              ),
            ),
          ),
          if (m != PayMode.card) const SizedBox(width: 10),
        ],
      ]);
}

// ───────────── Reception billing page

class _DeskBilling extends StatelessWidget {
  const _DeskBilling();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final today = dayOf(DateTime.now());
    final bills = s.billsBetween(today, today.add(const Duration(days: 1)));
    return PageBody(max: 900, children: [
      PageHead('Billing', sub: 'Bills made today at ${s.branch(s.me!.branchId!).name}', actions: [
        Btn('New bill', icon: Icons.receipt_long_rounded, kind: BtnKind.coral, big: true, onTap: () => openNewBill(context)),
      ]),
      const SizedBox(height: 26),
      if (bills.isEmpty) const Empty(Icons.receipt_long_outlined, 'No bills made today'),
      for (final b in bills) Padding(padding: const EdgeInsets.only(bottom: 10), child: BillTile(b: b)),
    ]);
  }
}

// ───────────── New bill

Future<void> openNewBill(BuildContext context, {Patient? patient}) =>
    showPanel(context, title: 'New bill', width: 600, builder: (c) => _NewBill(patient: patient));

class _NewBill extends StatefulWidget {
  final Patient? patient;
  const _NewBill({this.patient});
  @override
  State<_NewBill> createState() => _NewBillState();
}

class _NewBillState extends State<_NewBill> {
  Patient? p;
  final items = <BillItem>[];
  final discount = TextEditingController();
  final paidCtrl = TextEditingController();
  bool full = true;
  PayMode mode = PayMode.cash;

  @override
  void initState() {
    super.initState();
    p = widget.patient;
    discount.addListener(() => setState(() {}));
    paidCtrl.addListener(() => setState(() {}));
  }

  int get total => items.fold(0, (t, i) => t + i.amount) - (int.tryParse(discount.text) ?? 0);
  int get paid => full ? total : (int.tryParse(paidCtrl.text) ?? 0).clamp(0, total);

  Future<void> _custom() async {
    final name = TextEditingController();
    final amt = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: T.bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text('Other item', style: T.display(24)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Field('What', ctrl: name, hint: 'e.g. Medicine', autofocus: true),
          const SizedBox(height: 14),
          Field('Amount ₹', ctrl: amt, type: TextInputType.number, formatters: [FilteringTextInputFormatter.digitsOnly]),
        ]),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [Btn('Add', kind: BtnKind.teal, onTap: () => Navigator.pop(c, true))],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty && int.tryParse(amt.text) != null) {
      setState(() => items.add(BillItem(name.text.trim(), int.parse(amt.text))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final phone = isPhone(context);
    return Column(children: [
      Expanded(
        child: ListView(padding: EdgeInsets.fromLTRB(phone ? 18 : 24, 8, phone ? 18 : 24, 24), children: [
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
                Expanded(child: Text(p?.name ?? 'Choose patient', style: T.body(17, color: p == null ? T.inkSoft : T.ink, w: FontWeight.w600))),
                if (p != null) Text('Change', style: T.body(14, color: T.teal, w: FontWeight.w700)),
              ]),
            ),
          ),
          const SizedBox(height: 22),
          Text('What was done? Tap to add', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
          const SizedBox(height: 10),
          LayoutBuilder(builder: (c, cons) {
            final cols = cons.maxWidth > 460 ? 3 : 2;
            final w = (cons.maxWidth - 8 * (cols - 1)) / cols;
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in treatments)
                SizedBox(
                  width: w,
                  child: Builder(builder: (c) {
                    final on = items.any((i) => i.name == t.name);
                    return Press(
                      onTap: () => setState(() => on ? items.removeWhere((i) => i.name == t.name) : items.add(BillItem(t.name, t.price))),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: on ? T.teal : T.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: on ? T.teal : T.line),
                        ),
                        child: Row(children: [
                          Icon(on ? Icons.check_circle_rounded : t.icon, size: 20, color: on ? Colors.white : T.teal),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(14, color: on ? Colors.white : T.ink, w: FontWeight.w800)),
                              Text(rupee(t.price), style: T.num(13, color: on ? T.tealSoft : T.inkSoft, w: FontWeight.w600)),
                            ]),
                          ),
                        ]),
                      ),
                    );
                  }),
                ),
              SizedBox(
                width: w,
                child: Press(
                  onTap: _custom,
                  child: Container(
                    height: 62,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: T.line, width: 1.4)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.add_rounded, color: T.inkSoft),
                      const SizedBox(width: 6),
                      Text('Other', style: T.body(14.5, color: T.inkSoft, w: FontWeight.w800)),
                    ]),
                  ),
                ),
              ),
            ]);
          }),
          const SizedBox(height: 22),
          // receipt
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: T.line)),
            child: Column(children: [
              if (items.isEmpty) Padding(padding: const EdgeInsets.all(8), child: Text('Nothing added yet', style: T.body(15, color: T.inkFaint))),
              for (final i in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    Expanded(child: Text(i.name, style: T.body(15.5, w: FontWeight.w600))),
                    Text(rupee(i.amount), style: T.num(15.5)),
                    const SizedBox(width: 4),
                    InkWell(onTap: () => setState(() => items.remove(i)), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.close_rounded, size: 18, color: T.inkFaint))),
                  ]),
                ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text('Discount', style: T.body(15, color: T.inkSoft, w: FontWeight.w600))),
                SizedBox(
                  width: 120,
                  child: TextField(
                    controller: discount,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textAlign: TextAlign.right,
                    style: T.num(15.5),
                    decoration: const InputDecoration(hintText: '₹0', isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                  ),
                ),
              ]),
              const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1)),
              Row(children: [
                Expanded(child: Text('Total', style: T.display(22))),
                Text(rupee(total < 0 ? 0 : total), style: T.display(30)),
              ]),
            ]),
          ),
          const SizedBox(height: 22),
          Text('Paid now', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(children: [
            Pill('Full amount', big: true, on: full, onTap: () => setState(() => full = true)),
            const SizedBox(width: 8),
            Pill('Part', big: true, on: !full, onTap: () => setState(() => full = false)),
            if (!full) ...[
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: paidCtrl,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: T.num(17),
                  decoration: const InputDecoration(hintText: '₹ amount'),
                ),
              ),
            ],
          ]),
          const SizedBox(height: 16),
          _ModePicker(mode: mode, onChange: (m) => setState(() => mode = m)),
        ]),
      ),
      Container(
        padding: EdgeInsets.fromLTRB(phone ? 18 : 24, 14, phone ? 18 : 24, 18),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: T.line))),
        child: Btn(
          p == null ? 'Choose patient first' : (items.isEmpty ? 'Add what was done' : 'Save bill · ${rupee(paid)} paid'),
          icon: Icons.check_rounded,
          kind: BtnKind.coral,
          big: true,
          expand: true,
          onTap: p == null || items.isEmpty
              ? null
              : () {
                  s.addBill(Bill(
                    id: newId(),
                    patientId: p!.id,
                    branchId: p!.branchId,
                    date: DateTime.now(),
                    items: List.of(items),
                    discount: int.tryParse(discount.text) ?? 0,
                    paid: paid,
                    mode: mode,
                  ));
                  Navigator.pop(context);
                  toast(context, 'Bill saved');
                },
        ),
      ),
    ]);
  }
}

// ───────────── Expenses (doctor)

class _Expenses extends StatelessWidget {
  final DateTime month;
  const _Expenses({required this.month});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final list = s.expensesBetween(month, DateTime(month.year, month.month + 1));
    final total = list.fold(0, (t, e) => t + e.amount);
    final byCat = <String, int>{};
    for (final e in list) {
      byCat[e.category] = (byCat[e.category] ?? 0) + e.amount;
    }
    final cats = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final wide = isWide(context);

    final summary = Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Spent this month', style: T.body(15, color: T.inkSoft, w: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(rupee(total), style: T.display(40)),
        const SizedBox(height: 18),
        // stacked bar
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 16,
            child: Row(children: [
              for (final e in cats) Expanded(flex: e.value, child: Container(color: catOf(e.key).color, margin: const EdgeInsets.only(right: 2))),
              if (cats.isEmpty) Expanded(child: Container(color: T.sunk)),
            ]),
          ),
        ),
        const SizedBox(height: 18),
        for (final e in cats)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: T.sunk, borderRadius: BorderRadius.circular(8)),
                child: Icon(catOf(e.key).icon, size: 18, color: T.inkSoft),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(e.key, style: T.body(15.5, w: FontWeight.w700))),
              Text('${(e.value * 100 / (total == 0 ? 1 : total)).round()}%', style: T.body(13.5, color: T.inkFaint, w: FontWeight.w700)),
              const SizedBox(width: 14),
              SizedBox(width: 90, child: Text(rupee(e.value), textAlign: TextAlign.right, style: T.num(15.5))),
            ]),
          ),
      ]),
    );

    final entries = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (list.isEmpty) const Empty(Icons.savings_outlined, 'No expenses this month'),
      for (final e in list)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: T.line)),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: T.sunk, borderRadius: BorderRadius.circular(8)),
              child: Icon(catOf(e.category).icon, size: 18, color: T.inkSoft),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.category, style: T.body(15.5, w: FontWeight.w800)),
                Text([shortDate(e.date), if (e.branchId != null) s.branch(e.branchId!).name, if (e.note.isNotEmpty) e.note].join('  ·  '),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: T.body(13, color: T.inkSoft)),
              ]),
            ),
            Text(rupee(e.amount), style: T.num(16.5)),
          ]),
        ),
    ]);

    if (wide) {
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 5, child: summary),
        const SizedBox(width: 18),
        Expanded(flex: 6, child: entries),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [summary, const SizedBox(height: 18), entries]);
  }
}

Future<void> openNewExpense(BuildContext context) => showPanel(context, title: 'Add expense', width: 520, builder: (c) => const _NewExpense());

class _NewExpense extends StatefulWidget {
  const _NewExpense();
  @override
  State<_NewExpense> createState() => _NewExpenseState();
}

class _NewExpenseState extends State<_NewExpense> {
  String cat = 'Material';
  String? branchId;
  final amount = TextEditingController();
  final note = TextEditingController();
  DateTime date = DateTime.now();

  @override
  void initState() {
    super.initState();
    amount.addListener(() => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<Store>();
    branchId ??= s.branchFilter ?? s.branches.first.id;
    final amt = int.tryParse(amount.text) ?? 0;
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
          Text('What for?', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
          const SizedBox(height: 10),
          LayoutBuilder(builder: (c, cons) {
            final w = (cons.maxWidth - 16) / 3;
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final e in expenseCats)
                SizedBox(
                  width: w,
                  child: Press(
                    onTap: () => setState(() => cat = e.name),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      height: 88,
                      decoration: BoxDecoration(
                        color: cat == e.name ? e.color : T.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: cat == e.name ? e.color : T.line, width: 1.3),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(e.icon, color: cat == e.name ? Colors.white : e.color, size: 26),
                        const SizedBox(height: 6),
                        Text(e.name, style: T.body(14, color: cat == e.name ? Colors.white : T.ink, w: FontWeight.w800)),
                      ]),
                    ),
                  ),
                ),
            ]);
          }),
          const SizedBox(height: 22),
          Text('How much?', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
          const SizedBox(height: 8),
          TextField(
            controller: amount,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: T.display(36),
            decoration: InputDecoration(prefixText: '₹ ', prefixStyle: T.display(36, color: T.inkFaint), hintText: '0'),
          ),
          const SizedBox(height: 18),
          Text('Branch', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final b in s.branches) Pill(b.name, color: b.color, on: branchId == b.id, onTap: () => setState(() => branchId = b.id)),
          ]),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: Field('Note', ctrl: note, hint: 'Optional')),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Date', style: T.body(14, color: T.inkSoft, w: FontWeight.w700)),
              const SizedBox(height: 8),
              Btn(shortDate(date), icon: Icons.event_rounded, kind: BtnKind.ghost, onTap: () async {
                final d = await showDatePicker(context: context, firstDate: DateTime(2024), lastDate: DateTime.now(), initialDate: date);
                if (d != null) setState(() => date = d);
              }),
            ]),
          ]),
        ]),
      ),
      Container(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: T.line))),
        child: Btn(amt == 0 ? 'Enter amount' : 'Save ${rupee(amt)}', icon: Icons.check_rounded, kind: BtnKind.coral, big: true, expand: true, onTap: amt == 0
            ? null
            : () {
                s.addExpense(Expense(id: newId(), branchId: branchId, date: date, category: cat, amount: amt, note: note.text.trim()));
                Navigator.pop(context);
                toast(context, 'Expense saved');
              }),
      ),
    ]);
  }
}
