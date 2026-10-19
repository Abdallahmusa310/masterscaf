import 'package:flutter/material.dart';

/// The company rules HR controls (single row in the settings table).
class AppSettings {
  const AppSettings({
    required this.workStart,
    required this.graceMinutes,
    required this.deductionAfter,
    required this.yearlyLeaveDays,
    required this.weekendDays,
  });

  final TimeOfDay workStart;
  final int graceMinutes;
  final TimeOfDay deductionAfter;
  final int yearlyLeaveDays;

  /// ISO weekdays: Mon=1 ... Sun=7.
  final List<int> weekendDays;

  static TimeOfDay _parseTime(String value) {
    final parts = value.split(':'); // '08:00:00'
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  static String timeToDb(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:00';

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    workStart: _parseTime(json['work_start'] as String),
    graceMinutes: json['grace_minutes'] as int,
    deductionAfter: _parseTime(json['deduction_after'] as String),
    yearlyLeaveDays: json['yearly_leave_days'] as int,
    weekendDays: ((json['weekend_days'] as List).map((e) => e as int).toList())
      ..sort(),
  );

  Map<String, dynamic> toUpdate() => {
    'work_start': timeToDb(workStart),
    'grace_minutes': graceMinutes,
    'deduction_after': timeToDb(deductionAfter),
    'yearly_leave_days': yearlyLeaveDays,
    'weekend_days': weekendDays,
  };
}

class Holiday {
  const Holiday({required this.id, required this.date, required this.name});

  final String id;
  final DateTime date;
  final String name;

  factory Holiday.fromJson(Map<String, dynamic> json) => Holiday(
    id: json['id'] as String,
    date: DateTime.parse(json['holiday_date'] as String),
    name: json['name'] as String,
  );
}
