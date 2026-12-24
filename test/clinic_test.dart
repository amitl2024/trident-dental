import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:trident_dental/data/lang.dart';
import 'package:trident_dental/data/models.dart';
import 'package:trident_dental/data/store.dart';
import 'package:trident_dental/screens/new_patient.dart';
import 'package:trident_dental/services/printer.dart';
import 'package:trident_dental/services/whatsapp.dart';

Store desk() => Store()..login(const User('d1', 'Sangli desk', Role.desk, 'sangli', '2222'));

void main() {
  tearDown(() => currentLang = Lang.en);

  test('a part payment is dated today, lowers the due and counts in the day', () {
    final s = desk();
    final (p, bills) = s.dues.first;
    final b = bills.first;
    final due = b.due, before = s.collectedOn(DateTime.now(), mode: PayMode.upi);
    s.collect(b, 100, PayMode.upi);
    expect(b.due, due - 100);
    expect(s.collectedOn(DateTime.now(), mode: PayMode.upi), before + 100);
    s.collect(b, b.due, PayMode.cash);
    expect(s.dues.where((x) => x.$1 == p && x.$2.contains(b)), isEmpty);
  });

  test('reception sees dues of its own branch only, the doctor sees all', () {
    final s = desk();
    expect(s.dues.every((x) => x.$2.every((b) => b.branchId == 'sangli')), isTrue);
    final n = s.dues.length;
    s.login(const User('doc', 'Dr', Role.doctor, null, '1111'));
    expect(s.dues.length, greaterThan(n));
  });

  test('bill numbers run inside a branch', () {
    final s = desk();
    final last = s.bills.where((b) => b.branchId == 'sangli').map((b) => b.no).reduce((a, b) => a > b ? a : b);
    final b = Bill(id: 'x', patientId: s.myPatients.first.id, branchId: 'sangli', date: DateTime.now(), items: const [BillItem('Filling', 1500)], paid: 500);
    s.addBill(b);
    expect(b.no, last + 1);
    expect(b.code, 'S-${'${last + 1}'.padLeft(4, '0')}');
    expect(b.due, 1000);
  });

  test('closing the day compares counted cash with cash bills', () {
    final s = desk();
    final cash = s.collectedOn(DateTime.now(), branchId: 'sangli', mode: PayMode.cash);
    s.closeDay('sangli', DateTime.now(), cash - 50);
    expect(s.closingOf('sangli', DateTime.now())!.gap, -50);
    s.closeDay('sangli', DateTime.now(), cash);
    expect(s.closings.length, 1);
    expect(s.closings.first.gap, 0);
  });

  test('missed and overdue leave the list once a visit is booked', () {
    final s = desk();
    expect(s.missed.length, 2);
    expect(s.overdue.length, 2);
    s.book(patientId: s.missed.first.patientId, start: DateTime.now().add(const Duration(days: 2)));
    s.book(patientId: s.overdue.first.$1.id, start: DateTime.now().add(const Duration(days: 2)));
    expect(s.missed.length, 1);
    expect(s.overdue.length, 1);
    expect(s.nextWorkingDay.weekday, isNot(DateTime.sunday));
  });

  test('a late patient is marked and can be moved to another time', () {
    final s = desk();
    final now = DateTime.now();
    final a = s.apptsOn(now).firstWhere((a) => a.status == ApptStatus.booked);
    a.start = now.subtract(const Duration(minutes: 9));
    expect(a.minutesLate(now), 0);
    a.start = now.subtract(const Duration(minutes: 25));
    expect(a.minutesLate(now), 25);
    s.setStatus(a, ApptStatus.waiting);
    expect(a.minutesLate(now), 0);
    s.setStatus(a, ApptStatus.booked);
    a.reminder = Reminder.sent;
    final to = s.nextWorkingDay.add(const Duration(hours: 11));
    final token = s.appts.where((x) => x.branchId == 'sangli' && sameDay(x.start, to)).map((x) => x.token).fold(0, (m, t) => t > m ? t : m) + 1;
    s.reschedule(a, to);
    expect((a.start, a.token, a.status, a.reminder), (to, token, ApptStatus.booked, Reminder.scheduled));
    expect(s.toRemind, contains(a));
    expect(a.minutesLate(now), 0);
  });

  test('typed health problems are split at commas, blanks dropped', () {
    expect(typedAlerts(' epilepsy, ,Kidney problem,'), ['Epilepsy', 'Kidney problem']);
    expect(typedAlerts('  '), isEmpty);
    expect(typedAlerts('किडनीचा त्रास'), ['किडनीचा त्रास']);
  });

  test('WhatsApp numbers and the message for each kind of visit', () {
    expect(WhatsApp.number('98765 43210'), '919876543210');
    expect(WhatsApp.number('+91 98765-43210'), '919876543210');
    expect(WhatsApp.number('098765 43210'), '919876543210');
    expect(WhatsApp.number('12345'), isNull);
    final s = desk();
    final b = s.branch('sangli'), p = s.myPatients.first, now = DateTime.now();
    Appointment visit(ApptStatus st, Duration d) => Appointment(id: 'v', patientId: p.id, branchId: b.id, start: now.add(d), status: st);
    String text(ApptStatus st, Duration d) => WhatsApp.visitText(p, visit(st, d), b);
    expect(text(ApptStatus.booked, const Duration(days: 1)), contains('is booked for'));
    expect(text(ApptStatus.booked, const Duration(days: -2)), contains('We missed you'));
    expect(text(ApptStatus.missed, const Duration(days: -2)), contains('We missed you'));
    expect(text(ApptStatus.done, const Duration(hours: -1)), isNot(contains('booked')));
  });

  test('phrases with numbers, dates and branches are translated', () {
    currentLang = Lang.mr;
    expect(tr('Token 3 · 40 years'), 'टोकन 3 · 40 वर्षे');
    expect(tr('16 at Sangli'), 'सांगली येथे 16');
    expect(tr('Due ₹1,500'), 'बाकी ₹1,500');
    expect(tr('Waiting (2)'), 'थांबले आहेत (2)');
    expect(tr('Wed, 23 Dec'), 'बुध, 23 डिसें');
    expect(tr('Missed 14 Dec · Root canal'), '14 डिसें ला आले नाहीत · रूट कॅनाल');
    expect(tr('Cleaning, Consultation'), 'दात साफ करणे, सल्ला');
    expect(tr('Book 24 Dec, 2:00 PM'), '24 डिसें रोजी 2:00 PM ला ठरवा');
    expect(tr('25 min late'), '25 मिनिटे उशीर');
    expect(tr('Move to 24 Dec, 2:00 PM'), '24 डिसें, 2:00 PM ला बदला');
    expect(tr('Sunita Pawar · With the doctor'), 'Sunita Pawar · डॉक्टरांकडे');
    expect(tr('Rupali Chavan'), 'Rupali Chavan');
    currentLang = Lang.hi;
    expect(tr('₹9,000 from 7 patients'), '₹9,000, 7 मरीज़ों से');
    expect(tr('December 2026'), 'दिसंबर 2026');
  });

  test('bill message and bill PDF', () async {
    final s = desk();
    final (p, bills) = s.dues.first;
    final b = bills.first;
    final text = WhatsApp.billText(p, b, s.branch(b.branchId));
    expect(text, contains('Still to pay'));
    expect(text, contains(b.code));
    final pdf = await Printer.billPdf(p, b, s.branch(b.branchId));
    final out = Platform.environment['BILL_PDF'];
    if (out != null) File(out).writeAsBytesSync(pdf);
    expect(pdf.length, greaterThan(1000));
  });
}
