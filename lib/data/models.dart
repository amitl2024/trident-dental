import 'dart:typed_data';
import 'package:flutter/material.dart';

class Branch {
  final String id;
  final String name;
  final String area;
  final Color color;
  const Branch(this.id, this.name, this.area, this.color);
}

enum Role { doctor, desk }

class User {
  final String id;
  final String name;
  final Role role;
  final String? branchId; // null for doctor
  final String pin;
  const User(this.id, this.name, this.role, this.branchId, this.pin);
  bool get isDoctor => role == Role.doctor;
}

enum Gender { male, female, other }

class Doc {
  final String id;
  final String kind; // Insurance, ID proof, Old report, Other
  final String name;
  final Uint8List? bytes;
  final DateTime addedAt;
  Doc({required this.id, required this.kind, required this.name, this.bytes, required this.addedAt});
  bool get isImage {
    final n = name.toLowerCase();
    return n.endsWith('.png') || n.endsWith('.jpg') || n.endsWith('.jpeg') || n.endsWith('.webp');
  }
}

class Patient {
  final String id;
  String branchId;
  String name;
  String phone;
  int age;
  Gender gender;
  String address;
  List<String> alerts;
  final DateTime createdAt;
  List<Doc> docs;
  Uint8List? signature;
  DateTime? consentAt;
  Patient({
    required this.id,
    required this.branchId,
    required this.name,
    required this.phone,
    required this.age,
    required this.gender,
    this.address = '',
    List<String>? alerts,
    required this.createdAt,
    List<Doc>? docs,
    this.signature,
    this.consentAt,
  })  : alerts = alerts ?? [],
        docs = docs ?? [];

  String get initials {
    final p = name.trim().split(RegExp(r'\s+'));
    if (p.length == 1) return p.first.substring(0, 1).toUpperCase();
    return (p.first.substring(0, 1) + p.last.substring(0, 1)).toUpperCase();
  }

  String get code => 'IC-${id.substring(0, 4).toUpperCase()}';
}

class Xray {
  final String id;
  final Uint8List bytes;
  final String label;
  final DateTime addedAt;
  Xray({required this.id, required this.bytes, required this.label, required this.addedAt});
}

class RxItem {
  String medicine;
  String dose; // 1-0-1
  String when; // After food
  int days;
  RxItem({required this.medicine, this.dose = '1-0-1', this.when = 'After food', this.days = 5});
}

class Visit {
  final String id;
  final String patientId;
  final String branchId;
  final DateTime date;
  List<String> treatments;
  String note;
  List<String> teeth;
  List<Xray> xrays;
  List<RxItem> rx;
  String advice;
  Visit({
    required this.id,
    required this.patientId,
    required this.branchId,
    required this.date,
    List<String>? treatments,
    this.note = '',
    List<String>? teeth,
    List<Xray>? xrays,
    List<RxItem>? rx,
    this.advice = '',
  })  : treatments = treatments ?? [],
        teeth = teeth ?? [],
        xrays = xrays ?? [],
        rx = rx ?? [];
}

enum ApptStatus { booked, waiting, inChair, done, missed }

enum Reminder { scheduled, sent, off }

class Appointment {
  final String id;
  final String patientId;
  String branchId;
  DateTime start;
  int minutes;
  String reason;
  ApptStatus status;
  int token;
  Reminder reminder;
  Appointment({
    required this.id,
    required this.patientId,
    required this.branchId,
    required this.start,
    this.minutes = 30,
    this.reason = 'Check-up',
    this.status = ApptStatus.booked,
    this.token = 0,
    this.reminder = Reminder.scheduled,
  });
  DateTime get end => start.add(Duration(minutes: minutes));

  /// Minutes past the booked time for someone who has not arrived yet. The first 10 do not count.
  int minutesLate(DateTime now) {
    final m = now.difference(start).inMinutes;
    return status == ApptStatus.booked && m >= 10 ? m : 0;
  }
}

enum PayMode { cash, upi, card }

class BillItem {
  final String name;
  final int amount;
  const BillItem(this.name, this.amount);
}

/// Money received against a bill, on the day it came in.
class Payment {
  final DateTime at;
  final int amount;
  final PayMode mode;
  const Payment(this.at, this.amount, this.mode);
}

/// A branch's cash count at the end of a day.
class DayClose {
  final String branchId;
  final DateTime day;
  final int expected, counted;
  const DayClose({required this.branchId, required this.day, required this.expected, required this.counted});
  int get gap => counted - expected;
}

class Bill {
  final String id;
  final String patientId;
  final String branchId;
  final DateTime date;
  final List<BillItem> items;
  int discount;
  int no; // running number inside the branch, given by the store
  final List<Payment> payments;
  Bill({
    required this.id,
    required this.patientId,
    required this.branchId,
    required this.date,
    required this.items,
    this.discount = 0,
    this.no = 0,
    required int paid,
    PayMode mode = PayMode.cash,
  }) : payments = [if (paid > 0) Payment(date, paid, mode)];

  /// S-0042: branch letter and running number.
  String get code => '${branchId[0].toUpperCase()}-${'$no'.padLeft(4, '0')}';
  int get paid => payments.fold(0, (t, p) => t + p.amount);
  PayMode get mode => payments.isEmpty ? PayMode.cash : payments.last.mode;
  int get total => items.fold(0, (s, i) => s + i.amount) - discount;
  int get due => (total - paid).clamp(0, 1 << 31);
}

class Expense {
  final String id;
  final String? branchId;
  final DateTime date;
  final String category;
  final int amount;
  final String note;
  Expense({required this.id, this.branchId, required this.date, required this.category, required this.amount, this.note = ''});
}
