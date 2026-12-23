import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/printer.dart';
import '../services/whatsapp.dart';
import '../theme/tokens.dart';
import '../widgets/ui.dart';
import 'money.dart';

String modeName(PayMode m) => switch (m) { PayMode.cash => 'Cash', PayMode.upi => 'UPI', PayMode.card => 'Card' };

/// One bill: what it was for, what came in, and print or send it.
Future<void> openBill(BuildContext context, Bill b) => showPanel(context, title: 'Bill', width: 480, builder: (c) => _BillView(b: b));

class _BillView extends StatelessWidget {
  final Bill b;
  const _BillView({required this.b});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final p = s.patient(b.patientId);
    final br = s.branch(b.branchId);
    final side = isPhone(context) ? 16.0 : 24.0;
    Widget line(String k, String v, {TextStyle? style}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Expanded(child: Text(k, style: style ?? T.body(16))),
            const SizedBox(width: 12),
            Text(v, style: style ?? T.num(16, w: FontWeight.w500)),
          ]),
        );

    return Column(children: [
      Expanded(
        child: ListView(padding: EdgeInsets.fromLTRB(side, 8, side, 24), children: [
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(p.name, style: T.display(20)),
              const SizedBox(height: 2),
              Text('${b.code}  ·  ${dateOf(b.date)}  ·  ${br.name}', style: T.body(14, color: T.inkSoft)),
              const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1)),
              for (final i in b.items) line(i.name, rupee(i.amount)),
              if (b.discount > 0) line('Discount', '−${rupee(b.discount)}', style: T.num(16, color: T.inkSoft, w: FontWeight.w500)),
              const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1)),
              Row(children: [
                Expanded(child: Text('Total', style: T.display(20))),
                Text(rupee(b.total), style: T.display(30)),
              ]),
            ]),
          ),
          const SizedBox(height: 20),
          const Label('Payments'),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(children: [
              for (final x in b.payments) line('${shortDate(x.at)}  ·  ${modeName(x.mode)}', rupee(x.amount)),
              if (b.due > 0)
                line('Still to pay', rupee(b.due), style: T.num(16, color: T.warn))
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    const Icon(Icons.check_circle_rounded, size: 18, color: T.good),
                    const SizedBox(width: 6),
                    Text('Paid', style: T.body(16, color: T.good, w: FontWeight.w600)),
                  ]),
                ),
            ]),
          ),
        ]),
      ),
      Container(
        padding: EdgeInsets.fromLTRB(side, 12, side, 16),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: T.line))),
        child: Column(children: [
          if (b.due > 0) ...[
            Btn('Take payment', icon: Icons.payments_outlined, big: true, expand: true, onTap: () => takePayment(context, [b])),
            const SizedBox(height: 8),
          ],
          Row(children: [
            Expanded(child: Btn('Print bill', icon: Icons.print_outlined, kind: BtnKind.ghost, big: true, expand: true, onTap: () => Printer.bill(p, b, br))),
            const SizedBox(width: 8),
            Expanded(
              child: Btn('WhatsApp',
                  icon: Icons.chat_outlined, kind: b.due > 0 ? BtnKind.ghost : BtnKind.teal, big: true, expand: true, onTap: () => WhatsApp.open(p.phone, WhatsApp.billText(p, b, br))),
            ),
          ]),
        ]),
      ),
    ]);
  }
}

/// Takes money against one patient's unpaid bills, oldest first.
Future<void> takePayment(BuildContext context, List<Bill> bills) => showPanel(context, title: 'Take payment', width: 460, builder: (c) => _Pay(bills: bills, outer: context));

class _Pay extends StatefulWidget {
  final List<Bill> bills;
  final BuildContext outer;
  const _Pay({required this.bills, required this.outer});
  @override
  State<_Pay> createState() => _PayState();
}

class _PayState extends State<_Pay> {
  late final int due = widget.bills.fold(0, (t, b) => t + b.due);
  late final amount = TextEditingController(text: '$due')..addListener(() => setState(() {}));
  PayMode mode = PayMode.cash;

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  void _save(int amt) {
    final s = context.read<Store>();
    var left = amt;
    for (final b in widget.bills) {
      final x = left.clamp(0, b.due);
      if (x > 0) s.collect(b, x, mode);
      left -= x;
    }
    Navigator.pop(context);
    if (widget.outer.mounted) toast(widget.outer, 'Payment saved');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<Store>();
    final amt = int.tryParse(amount.text) ?? 0;
    final ok = amt > 0 && amt <= due;
    return ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
      Text(s.patient(widget.bills.first.patientId).name, style: T.body(16, w: FontWeight.w600)),
      const SizedBox(height: 16),
      Text('Still to pay', style: T.body(15, color: T.inkSoft)),
      Text(rupee(due), style: T.display(48, color: T.warn)),
      const SizedBox(height: 20),
      Text('Amount received', style: T.body(14, color: T.inkSoft, w: FontWeight.w600)),
      const SizedBox(height: 8),
      TextField(
        controller: amount,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: T.num(20),
        decoration: InputDecoration(prefixText: '₹ ', prefixStyle: T.num(20, color: T.inkFaint)),
      ),
      if (amt > due) ...[const SizedBox(height: 6), Text('Full ${rupee(due)}', style: T.body(14, color: T.danger))],
      const SizedBox(height: 20),
      ModePicker(mode: mode, onChange: (m) => setState(() => mode = m)),
      const SizedBox(height: 24),
      Btn(amt == 0 ? 'Enter amount' : 'Received ${rupee(amt)}', icon: Icons.check_rounded, big: true, expand: true, onTap: ok ? () => _save(amt) : null),
    ]);
  }
}
