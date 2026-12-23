import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import '../widgets/ui.dart';
import 'shell.dart';

class _Row {
  final Branch b;
  final int patients, newPatients, visits, collected, due, spent;
  _Row(this.b, this.patients, this.newPatients, this.visits, this.collected, this.due, this.spent);
  int get net => collected - spent;
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);

  List<_Row> _rows(Store s) {
    final to = DateTime(month.year, month.month + 1);
    final bills = s.billsBetween(month, to);
    final exps = s.expensesBetween(month, to);
    final visits = s.visits.where((v) => !v.date.isBefore(month) && v.date.isBefore(to)).toList();
    final appts = s.apptsBetween(month, to).where((a) => a.status == ApptStatus.done).toList();
    return [
      for (final b in s.branches.where((b) => s.branchFilter == null || s.branchFilter == b.id))
        _Row(
          b,
          {...visits.where((v) => v.branchId == b.id).map((v) => v.patientId), ...appts.where((a) => a.branchId == b.id).map((a) => a.patientId)}.length,
          s.patients.where((p) => p.branchId == b.id && !p.createdAt.isBefore(month) && p.createdAt.isBefore(to)).length,
          visits.where((v) => v.branchId == b.id).length + appts.where((a) => a.branchId == b.id).length,
          bills.where((x) => x.branchId == b.id).fold(0, (t, x) => t + x.paid),
          bills.where((x) => x.branchId == b.id).fold(0, (t, x) => t + x.due),
          exps.where((x) => x.branchId == b.id).fold(0, (t, x) => t + x.amount),
        ),
    ];
  }

  Future<void> _pdf(List<_Row> rows, Map<String, int> mix) async {
    final doc = pw.Document();
    final m = DateFormat('MMMM yyyy').format(month);
    String r(int v) => 'Rs. ${NumberFormat('#,##,##0', 'en_IN').format(v)}';
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (c) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(clinicName, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: const PdfColor.fromInt(0xFF1A5BA6))),
        pw.Text('Monthly report · $m', style: const pw.TextStyle(fontSize: 12)),
        pw.SizedBox(height: 16),
        pw.TableHelper.fromTextArray(
          headers: ['Branch', 'Patients', 'New', 'Visits', 'Collected', 'To collect', 'Expenses', 'Net'],
          data: [
            for (final x in rows) [x.b.name, '${x.patients}', '${x.newPatients}', '${x.visits}', r(x.collected), r(x.due), r(x.spent), r(x.net)],
            [
              'Total',
              '${rows.fold(0, (t, x) => t + x.patients)}',
              '${rows.fold(0, (t, x) => t + x.newPatients)}',
              '${rows.fold(0, (t, x) => t + x.visits)}',
              r(rows.fold(0, (t, x) => t + x.collected)),
              r(rows.fold(0, (t, x) => t + x.due)),
              r(rows.fold(0, (t, x) => t + x.spent)),
              r(rows.fold(0, (t, x) => t + x.net)),
            ],
          ],
          headerStyle: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
          cellStyle: const pw.TextStyle(fontSize: 9.5),
          headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFEDF0F3)),
        ),
        pw.SizedBox(height: 16),
        pw.Text('Treatments done', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(headers: ['Treatment', 'Count'], data: [for (final e in mix.entries) [e.key, '${e.value}']], cellStyle: const pw.TextStyle(fontSize: 10)),
      ]),
    ));
    await Printing.sharePdf(bytes: await doc.save(), filename: 'Infernos-report-${DateFormat('yyyy-MM').format(month)}.pdf');
  }

  Future<void> _excel(List<_Row> rows) async {
    final csv = StringBuffer('Branch,Patients,New patients,Visits,Collected,To collect,Expenses,Net\n');
    for (final x in rows) {
      csv.writeln('${x.b.name},${x.patients},${x.newPatients},${x.visits},${x.collected},${x.due},${x.spent},${x.net}');
    }
    final bytes = Uint8List.fromList(utf8.encode(csv.toString()));
    await FilePicker.saveFile(fileName: 'Infernos-report-${DateFormat('yyyy-MM').format(month)}.csv', bytes: bytes);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final rows = _rows(s);
    final to = DateTime(month.year, month.month + 1);
    final visits = s.visits.where((v) => !v.date.isBefore(month) && v.date.isBefore(to) && (s.branchFilter == null || v.branchId == s.branchFilter)).toList();
    final mix = <String, int>{};
    for (final v in visits) {
      for (final t in v.treatments) {
        mix[t] = (mix[t] ?? 0) + 1;
      }
    }
    final mixSorted = Map.fromEntries(mix.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));
    final daysIn = DateTime(month.year, month.month + 1, 0).day;
    final perDay = List.generate(daysIn, (i) {
      final d = DateTime(month.year, month.month, i + 1);
      return visits.where((v) => sameDay(v.date, d)).length + s.apptsBetween(d, DateTime(d.year, d.month, d.day + 1)).where((a) => a.status == ApptStatus.done).length;
    });
    final totals = (
      rows.fold(0, (t, x) => t + x.patients),
      rows.fold(0, (t, x) => t + x.newPatients),
      rows.fold(0, (t, x) => t + x.collected),
      rows.fold(0, (t, x) => t + x.net),
    );
    final phone = isPhone(context);

    return PageBody(children: [
      PageHead('Reports', sub: 'How the clinic did, month by month', actions: [
        Btn('PDF', icon: Icons.picture_as_pdf_outlined, kind: BtnKind.ghost, onTap: () => _pdf(rows, mixSorted)),
        Btn('Excel', icon: Icons.table_view_outlined, kind: BtnKind.ghost, onTap: () => _excel(rows)),
      ]),
      const SizedBox(height: 20),
      const BranchBar(),
      const SizedBox(height: 16),
      Row(children: [
        _arrow(Icons.chevron_left_rounded, () => setState(() => month = DateTime(month.year, month.month - 1))),
        const SizedBox(width: 12),
        Text(DateFormat('MMMM yyyy').format(month), style: T.display(phone ? 24 : 30)),
        const SizedBox(width: 12),
        _arrow(Icons.chevron_right_rounded, month.year == DateTime.now().year && month.month == DateTime.now().month ? null : () => setState(() => month = DateTime(month.year, month.month + 1))),
      ]),
      const SizedBox(height: 20),
      // One strip, four figures – reads like a printed summary, not tiles.
      Container(
        decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: T.line), boxShadow: T.lift),
        child: LayoutBuilder(builder: (c, cons) {
          final items = [
            ('Patients seen', '${totals.$1}', T.ink, Icons.people_outline_rounded),
            ('New patients', '${totals.$2}', T.ink, Icons.person_add_alt_1_outlined),
            ('Collected', rupee(totals.$3), T.ink, Icons.currency_rupee_rounded),
            ('After expenses', rupee(totals.$4), totals.$4 >= 0 ? T.good : T.danger, Icons.account_balance_wallet_outlined),
          ];
          final cols = cons.maxWidth > 760 ? 4 : 2;
          return Wrap(children: [
            for (var i = 0; i < items.length; i++)
              Container(
                width: cons.maxWidth / cols,
                padding: EdgeInsets.all(phone ? 16 : 20),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: i % cols == 0 ? Colors.transparent : T.line),
                    top: BorderSide(color: i < cols ? Colors.transparent : T.line),
                  ),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(items[i].$4, size: 18, color: T.inkFaint),
                    const SizedBox(width: 8),
                    Expanded(child: Text(items[i].$1, style: T.body(14, color: T.inkSoft))),
                  ]),
                  const SizedBox(height: 6),
                  FittedBox(fit: BoxFit.scaleDown, child: Text(items[i].$2, style: T.display(phone ? 28 : 36, color: items[i].$3))),
                ]),
              ),
          ]);
        }),
      ),
      const SizedBox(height: 32),
      const Label('Visits each day'),
      Panel(child: _DayBars(values: perDay, month: month)),
      const SizedBox(height: 32),
      LayoutBuilder(builder: (c, cons) {
        final mixPanel = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Label('Treatments done'),
          Panel(
            child: mixSorted.isEmpty
                ? const Empty(Icons.healing_outlined, 'No treatments this month')
                : Column(children: [
                    for (final e in mixSorted.entries)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(children: [
                          SizedBox(width: 120, child: Text(e.key, style: T.body(15, w: FontWeight.w600))),
                          Expanded(
                            child: LayoutBuilder(builder: (c, k) {
                              final w = k.maxWidth * e.value / mixSorted.values.first;
                              return Align(
                                alignment: Alignment.centerLeft,
                                child: Container(height: 14, width: w < 6 ? 6 : w, decoration: BoxDecoration(color: T.brand, borderRadius: BorderRadius.circular(8))),
                              );
                            }),
                          ),
                          SizedBox(width: 40, child: Text('${e.value}', textAlign: TextAlign.right, style: T.num(15))),
                        ]),
                      ),
                  ]),
          ),
        ]);
        final branchPanel = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Label('Branches'),
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 20),
            child: Column(children: [
              for (final x in rows)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: x == rows.last ? Colors.transparent : T.line))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(width: 12, height: 12, decoration: BoxDecoration(color: x.b.color, borderRadius: BorderRadius.circular(4))),
                      const SizedBox(width: 8),
                      Expanded(child: Text(x.b.name, style: T.body(16, w: FontWeight.w600))),
                      Text(rupee(x.net), style: T.num(16, color: x.net >= 0 ? T.good : T.danger)),
                    ]),
                    const SizedBox(height: 8),
                    Wrap(spacing: 18, runSpacing: 6, children: [
                      _kv('Patients', '${x.patients}'),
                      _kv('New', '${x.newPatients}'),
                      _kv('In', rupee(x.collected)),
                      _kv('Out', rupee(x.spent)),
                      if (x.due > 0) _kv('Owed', rupee(x.due), color: T.warn),
                    ]),
                  ]),
                ),
            ]),
          ),
        ]);
        if (cons.maxWidth > 900) {
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: mixPanel), const SizedBox(width: 16), Expanded(child: branchPanel)]);
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [mixPanel, const SizedBox(height: 32), branchPanel]);
      }),
    ]);
  }

  Widget _kv(String k, String v, {Color color = T.ink}) => Row(mainAxisSize: MainAxisSize.min, children: [
        Text('$k ', style: T.body(14, color: T.inkSoft, w: FontWeight.w500)),
        Text(v, style: T.num(15, color: color)),
      ]);

  Widget _arrow(IconData i, VoidCallback? f) => Press(
        onTap: f,
        child: Container(width: 44, height: 44, decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: T.line)), child: Icon(i)),
      );
}

class _DayBars extends StatelessWidget {
  final List<int> values;
  final DateTime month;
  const _DayBars({required this.values, required this.month});
  @override
  Widget build(BuildContext context) {
    final maxV = values.fold(1, (m, v) => v > m ? v : m);
    final today = DateTime.now();
    return SizedBox(
      height: 190,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            child: Tooltip(
              message: '${i + 1} ${DateFormat('MMM').format(month)} · ${values[i]} visits',
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                if (values[i] == maxV && maxV > 0) Text('${values[i]}', style: T.num(12, color: T.brand)),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: Duration(milliseconds: 300 + i * 12),
                  curve: Curves.easeOutCubic,
                  height: values[i] == 0 ? 3 : 140 * values[i] / maxV,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: values[i] == maxV ? T.brand : (sameDay(DateTime(month.year, month.month, i + 1), today) ? T.inkSoft : const Color(0xFFC5D4E5)),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 16,
                  child: OverflowBox(maxWidth: 32, child: Text((i + 1) % 5 == 0 || i == 0 ? '${i + 1}' : '', textAlign: TextAlign.center, softWrap: false, style: T.num(12, color: T.inkFaint, w: FontWeight.w400))),
                ),
              ]),
            ),
          ),
      ]),
    );
  }
}
