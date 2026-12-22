import 'dart:math';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'catalog.dart';
import 'models.dart';

const _uuid = Uuid();
String newId() => _uuid.v4().replaceAll('-', '');

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);
bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// In-memory store with demo data. The public methods are the contract the
/// cloud backend (Supabase) will implement later, so screens won't change.
class Store extends ChangeNotifier {
  final branches = const <Branch>[
    Branch('sangli', 'Sangli', 'Vishrambag', Color(0xFF4E9384)),
    Branch('miraj', 'Miraj', 'Market Yard', Color(0xFFC29550)),
    Branch('kupwad', 'Kupwad', 'MIDC Road', Color(0xFF8577AE)),
  ];

  late final users = <User>[
    const User('doc', 'Dr. Patil', Role.doctor, null, '1111'),
    const User('d1', 'Sangli desk', Role.desk, 'sangli', '2222'),
    const User('d2', 'Miraj desk', Role.desk, 'miraj', '3333'),
    const User('d3', 'Kupwad desk', Role.desk, 'kupwad', '4444'),
  ];

  User? me;
  String? branchFilter; // doctor only. null = all branches

  final patients = <Patient>[];
  final visits = <Visit>[];
  final appts = <Appointment>[];
  final bills = <Bill>[];
  final expenses = <Expense>[];

  Store() {
    _seed();
  }

  // ───── session
  void login(User u) {
    me = u;
    branchFilter = null;
    notifyListeners();
  }

  void logout() {
    me = null;
    notifyListeners();
  }

  void setBranchFilter(String? id) {
    branchFilter = id;
    notifyListeners();
  }

  Branch branch(String id) => branches.firstWhere((b) => b.id == id);

  /// The branch new records belong to.
  String get workingBranch => me?.branchId ?? branchFilter ?? branches.first.id;

  bool _visible(String branchId) {
    if (me == null) return false;
    if (!me!.isDoctor) return branchId == me!.branchId;
    return branchFilter == null || branchFilter == branchId;
  }

  // ───── patients
  List<Patient> get myPatients =>
      patients.where((p) => _visible(p.branchId)).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Patient patient(String id) => patients.firstWhere((p) => p.id == id);

  List<Patient> search(String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return myPatients;
    return myPatients
        .where((p) => p.name.toLowerCase().contains(s) || p.phone.contains(s) || p.code.toLowerCase().contains(s))
        .toList();
  }

  void addPatient(Patient p) {
    patients.add(p);
    notifyListeners();
  }

  void touch() => notifyListeners();

  // ───── visits
  List<Visit> visitsOf(String pid) => visits.where((v) => v.patientId == pid).toList()..sort((a, b) => b.date.compareTo(a.date));

  void addVisit(Visit v) {
    visits.add(v);
    notifyListeners();
  }

  // ───── appointments
  List<Appointment> apptsOn(DateTime day) =>
      appts.where((a) => sameDay(a.start, day) && _visible(a.branchId)).toList()..sort((a, b) => a.start.compareTo(b.start));

  List<Appointment> apptsBetween(DateTime from, DateTime to) =>
      appts.where((a) => !a.start.isBefore(from) && a.start.isBefore(to) && _visible(a.branchId)).toList()
        ..sort((a, b) => a.start.compareTo(b.start));

  Appointment? nextApptOf(String pid) {
    final now = DateTime.now();
    final l = appts.where((a) => a.patientId == pid && a.start.isAfter(now) && a.status == ApptStatus.booked).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    return l.isEmpty ? null : l.first;
  }

  int _nextToken(String branchId, DateTime day) {
    final t = appts.where((a) => a.branchId == branchId && sameDay(a.start, day)).map((a) => a.token).fold(0, max);
    return t + 1;
  }

  Appointment book({required String patientId, required DateTime start, String reason = 'Check-up', bool remind = true}) {
    final p = patient(patientId);
    final a = Appointment(
      id: newId(),
      patientId: patientId,
      branchId: p.branchId,
      start: start,
      reason: reason,
      token: _nextToken(p.branchId, start),
      reminder: remind ? Reminder.scheduled : Reminder.off,
    );
    appts.add(a);
    notifyListeners();
    return a;
  }

  /// Walk-in: puts the patient straight into today's waiting queue.
  Appointment walkIn(String patientId, {String reason = 'Check-up'}) {
    final a = book(patientId: patientId, start: DateTime.now(), reason: reason, remind: false);
    setStatus(a, ApptStatus.waiting);
    return a;
  }

  /// The waiting list in the order the desk arranged it. First one goes in next.
  List<Appointment> waitingOn(DateTime day) => apptsOn(day).where((a) => a.status == ApptStatus.waiting).toList()
    ..sort((a, b) {
      final byPlace = a.queuePos.compareTo(b.queuePos);
      return byPlace != 0 ? byPlace : a.start.compareTo(b.start);
    });

  /// Puts [a] in the waiting list at [index], then renumbers the whole list.
  void moveToWaiting(Appointment a, int index) {
    final queue = waitingOn(a.start)..remove(a);
    queue.insert(index.clamp(0, queue.length), a);
    for (var i = 0; i < queue.length; i++) {
      queue[i].queuePos = i;
    }
    a.status = ApptStatus.waiting;
    notifyListeners();
  }

  void setStatus(Appointment a, ApptStatus s) {
    if (s == ApptStatus.waiting) {
      // Joins after the last person with an earlier time, so a hand-made order is kept.
      final queue = waitingOn(a.start)..remove(a);
      moveToWaiting(a, queue.lastIndexWhere((o) => !o.start.isAfter(a.start)) + 1);
      return;
    }
    if (s == ApptStatus.inChair) {
      for (final o in appts.where((o) => o.branchId == a.branchId && o.status == ApptStatus.inChair)) {
        o.status = ApptStatus.done;
      }
    }
    a.status = s;
    notifyListeners();
  }

  // ───── money
  List<Bill> billsBetween(DateTime from, DateTime to) =>
      bills.where((b) => !b.date.isBefore(from) && b.date.isBefore(to) && _visible(b.branchId)).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  List<Bill> billsOf(String pid) => bills.where((b) => b.patientId == pid).toList()..sort((a, b) => b.date.compareTo(a.date));

  void addBill(Bill b) {
    bills.add(b);
    notifyListeners();
  }

  void collect(Bill b, int amount, PayMode mode) {
    b.paid += amount;
    b.mode = mode;
    notifyListeners();
  }

  List<Expense> expensesBetween(DateTime from, DateTime to) => expenses
      .where((e) => !e.date.isBefore(from) && e.date.isBefore(to) && (e.branchId == null || _visible(e.branchId!)))
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));

  void addExpense(Expense e) {
    expenses.add(e);
    notifyListeners();
  }

  // ───── demo data
  void _seed() {
    final r = Random(7);
    final now = DateTime.now();
    final today = dayOf(now);
    const first = [
      'Sunita', 'Rahul', 'Priya', 'Sachin', 'Kavita', 'Amol', 'Meena', 'Vikas', 'Pooja', 'Ganesh', 'Asha', 'Nitin',
      'Shubhangi', 'Rohit', 'Lata', 'Sagar', 'Anjali', 'Mahesh', 'Rupali', 'Prakash', 'Sneha', 'Deepak', 'Vaishali',
      'Suresh', 'Komal', 'Ajay', 'Manisha', 'Tushar', 'Shalini', 'Yogesh', 'Neha', 'Sanjay', 'Archana', 'Kiran', 'Swati', 'Omkar'
    ];
    const last = ['Jadhav', 'Patil', 'Kulkarni', 'Shinde', 'Pawar', 'Deshmukh', 'More', 'Chavan', 'Mane', 'Joshi', 'Kale', 'Gaikwad'];
    final female = {'Sunita', 'Priya', 'Kavita', 'Meena', 'Pooja', 'Asha', 'Shubhangi', 'Lata', 'Anjali', 'Rupali', 'Sneha', 'Vaishali', 'Komal', 'Manisha', 'Shalini', 'Neha', 'Archana', 'Swati'};

    for (var i = 0; i < first.length; i++) {
      final b = branches[i % 3];
      final f = first[i];
      patients.add(Patient(
        id: newId(),
        branchId: b.id,
        name: '$f ${last[r.nextInt(last.length)]}',
        phone: '9${(800000000 + r.nextInt(199999999)).toString()}',
        age: 8 + r.nextInt(62),
        gender: female.contains(f) ? Gender.female : Gender.male,
        address: ['Vishrambag', 'Gaonbhag', 'Market Yard', 'Ganesh Nagar', 'Shivaji Nagar', 'Kupwad MIDC'][r.nextInt(6)],
        alerts: r.nextInt(4) == 0 ? [alertOptions[r.nextInt(alertOptions.length)]] : [],
        createdAt: today.subtract(Duration(days: 2 + r.nextInt(150))),
        consentAt: today.subtract(Duration(days: 2 + r.nextInt(150))),
      ));
    }

    // Past visits + bills
    for (final p in patients) {
      final n = 1 + r.nextInt(3);
      for (var k = 0; k < n; k++) {
        final d = today.subtract(Duration(days: 3 + r.nextInt(80), hours: -10 - r.nextInt(8)));
        final t = [treatments[r.nextInt(6)].name];
        visits.add(Visit(
          id: newId(),
          patientId: p.id,
          branchId: p.branchId,
          date: d,
          treatments: t,
          note: [
            'Pain in lower right molar since 3 days. Deep caries seen.',
            'Bleeding gums while brushing. Tartar present. Cleaning done.',
            'Sensitivity to cold. Advised sensitive paste.',
            'Broken upper front tooth. Filling done, review after 1 week.',
            'Swelling reduced. Continue medicines.',
          ][r.nextInt(5)],
          teeth: <List<String>>[['46'], ['11', '21'], ['36'], ['17'], []][r.nextInt(5)],
          rx: r.nextBool()
              ? [RxItem(medicine: medicines[r.nextInt(3)], days: 5), RxItem(medicine: medicines[3 + r.nextInt(3)], dose: '1-0-1', days: 3)]
              : [],
          advice: 'Warm salt water rinse twice daily.',
        ));
        final items = t.map((e) => BillItem(e, priceOf(e))).toList();
        final total = items.fold(0, (s, i) => s + i.amount);
        bills.add(Bill(
          id: newId(),
          patientId: p.id,
          branchId: p.branchId,
          date: d,
          items: items,
          paid: r.nextInt(5) == 0 ? (total * 0.5).round() : total,
          mode: PayMode.values[r.nextInt(3)],
        ));
      }
    }

    // Today's queue per branch
    for (final b in branches) {
      final ps = patients.where((p) => p.branchId == b.id).toList()..shuffle(r);
      var token = 0;
      for (var k = 0; k < 7 && k < ps.length; k++) {
        // Queue placed around the current time so the demo always looks live.
        final base = DateTime(now.year, now.month, now.day, now.hour, now.minute >= 30 ? 30 : 0).subtract(const Duration(minutes: 90));
        final start = base.add(Duration(minutes: 30 * k + branches.indexOf(b) * 10));
        token++;
        final passed = start.isBefore(now.subtract(const Duration(minutes: 30)));
        final status = k < 2
            ? ApptStatus.done
            : k == 2
                ? ApptStatus.inChair
                : k < 5
                    ? ApptStatus.waiting
                    : ApptStatus.booked;
        appts.add(Appointment(
          id: newId(),
          patientId: ps[k].id,
          branchId: b.id,
          start: start,
          reason: visitReasons[r.nextInt(visitReasons.length)],
          status: status,
          token: token,
          reminder: passed ? Reminder.sent : Reminder.scheduled,
        ));
        if (status == ApptStatus.done) {
          final t = visitReasons.contains('Cleaning') ? 'Cleaning' : 'Consultation';
          bills.add(Bill(
            id: newId(),
            patientId: ps[k].id,
            branchId: b.id,
            date: start.add(const Duration(minutes: 30)),
            items: [BillItem(t, priceOf(t)), const BillItem('Consultation', 300)],
            paid: k == 1 ? 800 : priceOf(t) + 300,
            mode: k == 0 ? PayMode.upi : PayMode.cash,
          ));
        }
      }
      // Upcoming week
      for (var d = 1; d <= 13; d++) {
        final day = today.add(Duration(days: d));
        if (day.weekday == DateTime.sunday) continue;
        final count = 2 + r.nextInt(4);
        for (var k = 0; k < count; k++) {
          final p = ps[r.nextInt(ps.length)];
          appts.add(Appointment(
            id: newId(),
            patientId: p.id,
            branchId: b.id,
            start: day.add(Duration(hours: 10 + r.nextInt(9), minutes: r.nextBool() ? 0 : 30)),
            reason: visitReasons[r.nextInt(visitReasons.length)],
            token: k + 1,
          ));
        }
      }
    }

    // Expenses – last 3 months
    for (var m = 0; m < 3; m++) {
      final base = DateTime(now.year, now.month - m, 1);
      for (final b in branches) {
        expenses.add(Expense(id: newId(), branchId: b.id, date: base.add(const Duration(days: 1)), category: 'Rent', amount: 18000 + branches.indexOf(b) * 3000));
        expenses.add(Expense(id: newId(), branchId: b.id, date: base.add(const Duration(days: 4)), category: 'Salary', amount: 14000));
        expenses.add(Expense(id: newId(), branchId: b.id, date: base.add(Duration(days: 8 + r.nextInt(10))), category: 'Material', amount: 3000 + r.nextInt(6000), note: 'Composite, gloves, masks'));
        expenses.add(Expense(id: newId(), branchId: b.id, date: base.add(Duration(days: 12 + r.nextInt(10))), category: 'Electricity', amount: 1800 + r.nextInt(1500)));
        if (r.nextBool()) {
          expenses.add(Expense(id: newId(), branchId: b.id, date: base.add(Duration(days: 15 + r.nextInt(10))), category: 'Lab', amount: 2500 + r.nextInt(5000), note: 'Crown work'));
        }
      }
    }
    expenses.removeWhere((e) => e.date.isAfter(now));
  }
}
