import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../data/catalog.dart';
import '../data/models.dart';

const _teal = PdfColor.fromInt(0xFF1A5BA6);
const _coral = PdfColor.fromInt(0xFFB4500B);
const _soft = PdfColor.fromInt(0xFF4A5663);
const _line = PdfColor.fromInt(0xFFDEE3E8);

String _d(DateTime d) => DateFormat('d MMM yyyy').format(d);
String _g(Gender g) => switch (g) { Gender.male => 'M', Gender.female => 'F', Gender.other => 'O' };

pw.Widget _letterhead(Branch b) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
        pw.Expanded(
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(clinicName, style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: _teal)),
            pw.SizedBox(height: 3),
            pw.Text('Dr. Patil, BDS, MDS  ·  Reg. No. A-00000', style: const pw.TextStyle(fontSize: 10, color: _soft)),
          ]),
        ),
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Text('${b.name} branch', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          pw.Text('${b.area}, ${b.name}', style: const pw.TextStyle(fontSize: 10, color: _soft)),
          pw.Text('Mon to Sat, 10 am to 8 pm', style: const pw.TextStyle(fontSize: 10, color: _soft)),
        ]),
      ]),
      pw.SizedBox(height: 10),
      pw.Container(height: 3, color: _teal),
      pw.Container(height: 1.5, width: 80, color: _coral),
    ]);

pw.Widget _patientRow(Patient p, DateTime date) => pw.Container(
      margin: const pw.EdgeInsets.only(top: 14),
      padding: const pw.EdgeInsets.symmetric(vertical: 8),
      decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _line))),
      child: pw.Row(children: [
        pw.Expanded(child: pw.Text(p.name, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold))),
        pw.Text('${p.age} yrs / ${_g(p.gender)}    ${p.code}    ${_d(date)}', style: const pw.TextStyle(fontSize: 10.5, color: _soft)),
      ]),
    );

pw.Widget _sign() => pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Column(children: [
        pw.Container(width: 160, height: 1, color: _soft),
        pw.SizedBox(height: 4),
        pw.Text('Doctor\'s signature', style: const pw.TextStyle(fontSize: 9.5, color: _soft)),
      ]),
    );

class Printer {
  static Future<void> prescription(Patient p, Visit v, Branch b, {DateTime? nextVisit}) async {
    final doc = pw.Document(title: 'Prescription ${p.name}');
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a5,
      margin: const pw.EdgeInsets.all(28),
      build: (c) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        _letterhead(b),
        _patientRow(p, v.date),
        if (p.alerts.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 6),
            child: pw.Text('Medical alert: ${p.alerts.join(', ')}', style: pw.TextStyle(fontSize: 10, color: _coral, fontWeight: pw.FontWeight.bold)),
          ),
        if (v.treatments.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 10),
            child: pw.Text('Treatment: ${v.treatments.join(', ')}${v.teeth.isEmpty ? '' : '  (tooth ${v.teeth.join(', ')})'}',
                style: const pw.TextStyle(fontSize: 10.5)),
          ),
        pw.SizedBox(height: 14),
        pw.Text('Rx', style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold, color: _teal, fontStyle: pw.FontStyle.italic)),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          border: null,
          headerStyle: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: _soft),
          cellStyle: const pw.TextStyle(fontSize: 11),
          headerDecoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _line))),
          rowDecoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.5))),
          cellPadding: const pw.EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          headers: ['#', 'Medicine', 'Dose', 'When', 'Days'],
          columnWidths: {0: const pw.FixedColumnWidth(18), 2: const pw.FixedColumnWidth(48), 3: const pw.FixedColumnWidth(66), 4: const pw.FixedColumnWidth(34)},
          data: [
            for (var i = 0; i < v.rx.length; i++) ['${i + 1}', v.rx[i].medicine, v.rx[i].dose, v.rx[i].when, '${v.rx[i].days}'],
          ],
        ),
        if (v.advice.isNotEmpty) ...[
          pw.SizedBox(height: 14),
          pw.Text('Advice', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _soft)),
          pw.SizedBox(height: 3),
          pw.Text(v.advice, style: const pw.TextStyle(fontSize: 11)),
        ],
        if (nextVisit != null) ...[
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(color: const PdfColor.fromInt(0xFFE5EEF8), borderRadius: pw.BorderRadius.circular(6)),
            child: pw.Text('Next visit: ${DateFormat('EEEE, d MMM yyyy · h:mm a').format(nextVisit)}',
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _teal)),
          ),
        ],
        pw.Spacer(),
        _sign(),
      ]),
    ));
    await Printing.layoutPdf(onLayout: (_) => doc.save(), name: 'Rx-${p.name}-${_d(v.date)}');
  }

  static Future<void> bill(Patient p, Bill x, Branch b) async {
    await Printing.layoutPdf(onLayout: (_) => billPdf(p, x, b), name: 'Bill-${x.code}-${p.name}');
  }

  /// A5 bill. The built-in PDF font has no rupee sign, so amounts say Rs.
  static Future<Uint8List> billPdf(Patient p, Bill x, Branch b) {
    String rs(int v) => 'Rs. ${NumberFormat('#,##,##0', 'en_IN').format(v)}';
    pw.Widget sum(String k, String v, {bool bold = false, PdfColor? color}) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          child: pw.Row(children: [
            pw.Spacer(),
            pw.SizedBox(width: 90, child: pw.Text(k, style: pw.TextStyle(fontSize: 11, color: color ?? _soft))),
            pw.SizedBox(
              width: 90,
              child: pw.Text(v, textAlign: pw.TextAlign.right, style: pw.TextStyle(fontSize: bold ? 13 : 11, color: color, fontWeight: bold ? pw.FontWeight.bold : null)),
            ),
          ]),
        );
    final doc = pw.Document(title: 'Bill ${x.code}');
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a5,
      margin: const pw.EdgeInsets.all(28),
      build: (c) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        _letterhead(b),
        _patientRow(p, x.date),
        pw.SizedBox(height: 14),
        pw.Text('Bill ${x.code}', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: _teal)),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          border: null,
          headerStyle: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: _soft),
          cellStyle: const pw.TextStyle(fontSize: 11),
          headerDecoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _line))),
          rowDecoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.5))),
          cellPadding: const pw.EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          headers: ['#', 'Treatment', 'Amount'],
          columnWidths: {0: const pw.FixedColumnWidth(18), 1: const pw.FlexColumnWidth(), 2: const pw.FixedColumnWidth(90)},
          cellAlignments: {2: pw.Alignment.centerRight},
          headerAlignments: {2: pw.Alignment.centerRight},
          data: [for (var i = 0; i < x.items.length; i++) ['${i + 1}', x.items[i].name, rs(x.items[i].amount)]],
        ),
        pw.SizedBox(height: 8),
        if (x.discount > 0) sum('Discount', '- ${rs(x.discount)}'),
        sum('Total', rs(x.total), bold: true),
        for (final m in x.payments) sum('Paid ${DateFormat('d MMM').format(m.at)}', rs(m.amount)),
        if (x.due > 0) sum('Still to pay', rs(x.due), bold: true, color: _coral),
        pw.Spacer(),
        _sign(),
      ]),
    ));
    return doc.save();
  }

  static Future<void> casePaper(Patient p, List<Visit> visits, Branch b) async {
    final doc = pw.Document(title: 'Case paper ${p.name}');
    pw.Widget kv(String k, String v) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Row(children: [
            pw.SizedBox(width: 90, child: pw.Text(k, style: const pw.TextStyle(fontSize: 10, color: _soft))),
            pw.Expanded(child: pw.Text(v, style: const pw.TextStyle(fontSize: 11))),
          ]),
        );
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      header: (c) => c.pageNumber == 1 ? _letterhead(b) : pw.SizedBox(),
      build: (c) => [
        pw.SizedBox(height: 14),
        pw.Text('Case paper', style: pw.TextStyle(fontSize: 12, color: _coral, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Expanded(
            child: pw.Column(children: [
              kv('Name', p.name),
              kv('Patient no.', p.code),
              kv('Age / Sex', '${p.age} / ${_g(p.gender)}'),
              kv('Phone', p.phone),
              kv('Address', p.address.isEmpty ? '-' : p.address),
              kv('Registered', _d(p.createdAt)),
              kv('Medical alerts', p.alerts.isEmpty ? 'None' : p.alerts.join(', ')),
            ]),
          ),
          if (p.signature != null)
            pw.Column(children: [
              pw.Container(
                width: 150,
                height: 70,
                decoration: pw.BoxDecoration(border: pw.Border.all(color: _line)),
                child: pw.Image(pw.MemoryImage(p.signature!), fit: pw.BoxFit.contain),
              ),
              pw.SizedBox(height: 3),
              pw.Text('Consent signed ${p.consentAt == null ? '' : _d(p.consentAt!)}', style: const pw.TextStyle(fontSize: 9, color: _soft)),
            ]),
        ]),
        pw.SizedBox(height: 16),
        pw.Text('Visit history', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: _teal)),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          border: pw.TableBorder.all(color: _line, width: 0.6),
          headerStyle: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
          headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFEDF0F3)),
          cellStyle: const pw.TextStyle(fontSize: 9.5),
          cellAlignment: pw.Alignment.topLeft,
          cellPadding: const pw.EdgeInsets.all(5),
          headers: ['Date', 'Tooth', 'Treatment', 'Notes', 'Medicines'],
          columnWidths: {0: const pw.FixedColumnWidth(62), 1: const pw.FixedColumnWidth(40), 2: const pw.FixedColumnWidth(80)},
          data: [
            for (final v in visits)
              [_d(v.date), v.teeth.join(', '), v.treatments.join(', '), v.note, v.rx.map((r) => '${r.medicine} ${r.dose} x${r.days}d').join('\n')],
          ],
        ),
        pw.SizedBox(height: 30),
        _sign(),
      ],
    ));
    await Printing.layoutPdf(onLayout: (_) => doc.save(), name: 'Case-paper-${p.name}');
  }
}
