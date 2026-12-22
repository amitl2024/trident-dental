import 'package:flutter_test/flutter_test.dart';
import 'package:trident_dental/data/models.dart';
import 'package:trident_dental/data/store.dart';

void main() {
  test('age goes up on the yearly date, not before', () {
    final p = Patient(id: 'abcd', branchId: 'sangli', name: 'A B', phone: '9', age: 22, gender: Gender.female, createdAt: DateTime(2026, 9, 20));
    expect(p.ageOn(DateTime(2026, 12, 22)), 22);
    expect(p.ageOn(DateTime(2027, 9, 19)), 22);
    expect(p.ageOn(DateTime(2027, 9, 20)), 23);
    expect(p.ageOn(DateTime(2031, 1, 1)), 26);
    expect(p.ageOn(DateTime(2025, 1, 1)), 22);
  });

  group('waiting list', () {
    late Store s;
    late List<Appointment> q;
    late DateTime day;
    setUp(() {
      s = Store()..login(const User('d1', 'Sangli desk', Role.desk, 'sangli', ''));
      s.appts.clear();
      final ps = s.myPatients;
      day = DateTime(2030, 1, 7);
      q = [for (var i = 0; i < 4; i++) s.book(patientId: ps[i].id, start: day.add(Duration(hours: 10 + i)))];
      for (final a in q.take(3)) {
        s.setStatus(a, ApptStatus.waiting);
      }
    });

    test('starts in time order and keeps a new order', () {
      expect(s.waitingOn(day), [q[0], q[1], q[2]]);
      s.moveToWaiting(q[2], 0);
      expect(s.waitingOn(day), [q[2], q[0], q[1]]);
      s.moveToWaiting(q[2], 1);
      expect(s.waitingOn(day), [q[0], q[2], q[1]]);
    });

    test('a wrong Arrived goes back, and arriving again keeps the hand-made order', () {
      s.moveToWaiting(q[2], 0);
      s.setStatus(q[1], ApptStatus.booked);
      expect(s.waitingOn(day), [q[2], q[0]]);
      s.setStatus(q[1], ApptStatus.waiting);
      expect(s.waitingOn(day), [q[2], q[0], q[1]]);
      s.setStatus(q[3], ApptStatus.waiting);
      expect(s.waitingOn(day), [q[2], q[0], q[1], q[3]]);
    });
  });
}
