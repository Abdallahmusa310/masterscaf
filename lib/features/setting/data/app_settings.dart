import 'package:flutter/material.dart';

/// The company rules HR controls (single row in the settings table).
class AppSettings {
  const AppSettings({
    required this.workStart,
    required this.graceMinutes,
    required this.deductionAfter,
    required this.yearlyLeaveDays,
    required this.weekendDays,
    this.officeLat,
    this.officeLng,
    this.officeRadiusM = 200,
  });

  final TimeOfDay workStart;
  final int graceMinutes;
  final TimeOfDay deductionAfter;
  final int yearlyLeaveDays;

  /// ISO weekdays: Mon=1 ... Sun=7.
  final List<int> weekendDays;

  /// Company location. Both null = not set yet (no distance is shown or stored).
  final double? officeLat;
  final double? officeLng;

  /// Check-ins within this distance (metres) of the company location are "inside the work area".
  final int officeRadiusM;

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
    // numeric columns can arrive as int or double
    officeLat: (json['office_lat'] as num?)?.toDouble(),
    officeLng: (json['office_lng'] as num?)?.toDouble(),
    officeRadiusM: (json['office_radius_m'] as int?) ?? 200,
  );

  Map<String, dynamic> toUpdate() => {
    'work_start': timeToDb(workStart),
    'grace_minutes': graceMinutes,
    'deduction_after': timeToDb(deductionAfter),
    'yearly_leave_days': yearlyLeaveDays,
    'weekend_days': weekendDays,
    'office_lat': officeLat,
    'office_lng': officeLng,
    'office_radius_m': officeRadiusM,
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
