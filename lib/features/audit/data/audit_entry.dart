import 'dart:convert';

import 'package:intl/intl.dart';

class AuditChange {
  const AuditChange(this.label, this.from, this.to);

  final String label;
  final String from;
  final String to;
}

class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.createdAt,
    required this.actorName,
    required this.entity,
    required this.title,
    this.reason,
    this.changes = const [],
  });

  final int id;
  final DateTime createdAt;
  final String actorName;

  /// attendance | settings | profiles | holidays | departments
  final String entity;
  final String title;
  final String? reason;
  final List<AuditChange> changes;
}

/// Ids -> readable names (people and departments).
class AuditNames {
  const AuditNames({this.people = const {}, this.departments = const {}});

  final Map<String, String> people;
  final Map<String, String> departments;

  String person(Object? id) =>
      id == null ? '—' : (people['$id'] ?? 'Unknown user');
  String department(Object? id) =>
      id == null ? '—' : (departments['$id'] ?? 'Unknown department');
}

const _ignoredKeys = {
  'id',
  'created_at',
  'updated_at',
  'edited_by',
  'updated_by',
  'source',
};

const _labels = {
  'check_in': 'Check-in',
  'check_out': 'Check-out',
  'status': 'Status',
  'deduction_flag': 'Deduction flag',
  'work_start': 'Work starts',
  'grace_minutes': 'Grace period (min)',
  'deduction_after': 'Deduction after',
  'yearly_leave_days': 'Yearly leave days',
  'weekend_days': 'Weekend days',
  'employee_code': 'Employee ID',
  'department_id': 'Department',
  'manager_id': 'Manager',
  'role': 'Role',
  'name': 'Name',
  'email': 'Email',
  'holiday_date': 'Date',
};

const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _day(Object? value) => value == null
    ? ''
    : DateFormat('d MMM yyyy').format(DateTime.parse('$value'));

String _format(String key, Object? v, AuditNames names) {
  if (v == null) return '—';
  switch (key) {
    case 'department_id':
      return names.department(v);
    case 'manager_id':
      return names.person(v);
    case 'check_in':
    case 'check_out':
      return DateFormat(
        'd MMM, hh:mm a',
      ).format(DateTime.parse(v as String).toLocal());
    case 'work_start':
    case 'deduction_after':
      final s = v as String;
      return s.length >= 5 ? s.substring(0, 5) : s;
    case 'weekend_days':
      final days = (v as List).map((d) => _dayNames[(d as int) - 1]).toList();
      return days.isEmpty ? '(none)' : days.join(', ');
  }
  if (v is bool) return v ? 'Yes' : 'No';
  return '$v';
}

List<AuditChange> _diff(
  Map<String, dynamic>? before,
  Map<String, dynamic>? after,
  AuditNames names,
) {
  if (before == null || after == null) return const [];
  final changes = <AuditChange>[];
  for (final key in after.keys) {
    if (_ignoredKeys.contains(key)) continue;
    if (jsonEncode(before[key]) == jsonEncode(after[key])) continue;
    changes.add(
      AuditChange(
        _labels[key] ?? key,
        _format(key, before[key], names),
        _format(key, after[key], names),
      ),
    );
  }
  return changes;
}

String _title(
  String entity,
  String action,
  Map<String, dynamic>? before,
  Map<String, dynamic>? after,
  AuditNames names,
) {
  final data = after ?? before ?? const <String, dynamic>{};
  switch (entity) {
    case 'attendance':
      final who = names.person(data['employee_id']);
      final day = _day(data['work_date']);
      return action == 'DELETE'
          ? 'Deleted attendance of $who ($day)'
          : 'Edited attendance of $who ($day)';
    case 'settings':
      return 'Changed company settings';
    case 'profiles':
      final name = (data['name'] as String?) ?? 'an employee';
      if (action == 'DELETE') return 'Deleted account of $name';
      if (before != null &&
          after != null &&
          before['status'] != after['status']) {
        switch (after['status']) {
          case 'active':
            return before['status'] == 'disabled'
                ? 'Enabled account of $name'
                : 'Activated account of $name';
          case 'rejected':
            return 'Rejected account of $name';
          case 'disabled':
            return 'Disabled account of $name';
        }
        return 'Changed account status of $name';
      }
      if (before != null && after != null && before['role'] != after['role']) {
        return 'Changed role of $name';
      }
      return 'Edited details of $name';
    case 'holidays':
      final name = data['name'];
      final day = _day(data['holiday_date']);
      switch (action) {
        case 'INSERT':
          return 'Added holiday $name ($day)';
        case 'DELETE':
          return 'Deleted holiday $name ($day)';
      }
      return 'Edited holiday $name ($day)';
    case 'departments':
      final name = data['name'];
      switch (action) {
        case 'INSERT':
          return 'Created department $name';
        case 'DELETE':
          return 'Deleted department $name';
      }
      return 'Updated department $name';
  }
  return '$action on $entity';
}

Map<String, dynamic>? _asMap(Object? value) =>
    value == null ? null : Map<String, dynamic>.from(value as Map);

/// Turns a raw audit_log row into something an HR person can read.
AuditEntry buildAuditEntry(Map<String, dynamic> row, AuditNames names) {
  final entity = row['entity'] as String;
  final action = row['action'] as String;
  final before = _asMap(row['before']);
  final after = _asMap(row['after']);
  return AuditEntry(
    id: row['id'] as int,
    createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    actorName: names.person(row['actor_id']),
    entity: entity,
    title: _title(entity, action, before, after, names),
    reason: row['reason'] as String?,
    changes: _diff(before, after, names),
  );
}
