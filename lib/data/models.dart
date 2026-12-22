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
  final int ageWhenAdded; // the age typed on the day of createdAt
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
    required int age,
    required this.gender,
    this.address = '',
    List<String>? alerts,
    required this.createdAt,
    List<Doc>? docs,
    this.signature,
    this.consentAt,
  })  : ageWhenAdded = age,
        alerts = alerts ?? [],
        docs = docs ?? [];

  /// Today's age. Worked out every time, so it goes up by itself.
  int get age => ageOn(DateTime.now());

  /// The typed age plus one for every full year since the patient was added.
  int ageOn(DateTime day) {
    var years = day.year - createdAt.year;
    final reachedDate = day.month > createdAt.month || (day.month == createdAt.month && day.day >= createdAt.day);
    if (!reachedDate) years--;
    return ageWhenAdded + (years < 0 ? 0 : years);
  }

  String get initials {
    final p = name.trim().split(RegExp(r'\s+'));
    if (p.length == 1) return p.first.substring(0, 1).toUpperCase();
    return (p.first.substring(0, 1) + p.last.substring(0, 1)).toUpperCase();
  }

  String get code => 'TD-${id.substring(0, 4).toUpperCase()}';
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
  int queuePos; // place in the waiting list, changed by drag and drop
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
    this.queuePos = 0,
    this.reminder = Reminder.scheduled,
  });
  DateTime get end => start.add(Duration(minutes: minutes));
}

enum PayMode { cash, upi, card }

class BillItem {
  final String name;
  final int amount;
  const BillItem(this.name, this.amount);
}

class Bill {
  final String id;
  final String patientId;
  final String branchId;
  final DateTime date;
  final List<BillItem> items;
  int discount;
  int paid;
  PayMode mode;
  Bill({
    required this.id,
    required this.patientId,
    required this.branchId,
    required this.date,
    required this.items,
    this.discount = 0,
    required this.paid,
    this.mode = PayMode.cash,
  });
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
