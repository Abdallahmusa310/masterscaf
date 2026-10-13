import 'package:intl/intl.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AttendanceRepository {
  AttendanceRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static final _dateFormat = DateFormat('yyyy-MM-dd');

  // attendance has two links to profiles (employee_id and edited_by),
  // so the embed needs the "!employee_id" hint.
  static const _withEmployee =
      '*, employee:profiles!employee_id(name, employee_code)';

  /// Today's record (server date, Cairo time) or null if not checked in yet.
  Future<AttendanceRecord?> fetchToday() async {
    final rows = await _client.rpc('my_today_attendance') as List;
    if (rows.isEmpty) return null;
    return AttendanceRecord.fromJson(
      Map<String, dynamic>.from(rows.first as Map),
    );
  }

  /// All rules (one per day, time, status) are enforced by the database.
  Future<AttendanceRecord> checkIn(double lat, double lng) async {
    final row = await _client.rpc(
      'check_in',
      params: {'p_lat': lat, 'p_lng': lng},
    );
    return AttendanceRecord.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<AttendanceRecord> checkOut(double lat, double lng) async {
    final row = await _client.rpc(
      'check_out',
      params: {'p_lat': lat, 'p_lng': lng},
    );
    return AttendanceRecord.fromJson(Map<String, dynamic>.from(row as Map));
  }

  /// MY records for one month.
  Future<List<AttendanceRecord>> fetchMyMonth(DateTime month) =>
      fetchMonthOf(_client.auth.currentUser!.id, month);

  /// One employee's records for a month. Always filters by employee_id:
  /// HR and managers can read other people's rows, so the filter is what
  /// decides whose history is shown (RLS still limits who may be asked for).
  Future<List<AttendanceRecord>> fetchMonthOf(
    String employeeId,
    DateTime month,
  ) async {
    final first = DateTime(month.year, month.month, 1);
    final next = DateTime(month.year, month.month + 1, 1);
    final rows = await _client
        .from('attendance')
        .select()
        .eq('employee_id', employeeId)
        .gte('work_date', _dateFormat.format(first))
        .lt('work_date', _dateFormat.format(next))
        .order('work_date', ascending: false);
    return (rows as List)
        .map(
          (r) => AttendanceRecord.fromJson(Map<String, dynamic>.from(r as Map)),
        )
        .toList();
  }

  static const rangeLimit = 500;

  /// Everyone's records in a date range (RLS: HR all, manager their department).
  /// Returns at most [rangeLimit] rows; [truncated] tells the screen to warn.
  Future<({List<AttendanceRecord> records, bool truncated})> fetchRange(
    DateTime from,
    DateTime to,
  ) async {
    final rows = await _client
        .from('attendance')
        .select(_withEmployee)
        .gte('work_date', _dateFormat.format(from))
        .lte('work_date', _dateFormat.format(to))
        .order('work_date', ascending: false)
        .order('check_in', ascending: false)
        .limit(rangeLimit);
    final list = (rows as List)
        .map(
          (r) => AttendanceRecord.fromJson(Map<String, dynamic>.from(r as Map)),
        )
        .toList();
    return (records: list, truncated: list.length >= rangeLimit);
  }

  Future<AttendanceRecord> fetchById(String id) async {
    final row = await _client
        .from('attendance')
        .select(_withEmployee)
        .eq('id', id)
        .single();
    return AttendanceRecord.fromJson(Map<String, dynamic>.from(row));
  }

  /// HR only (checked in the database). A reason is required and the change
  /// is written to the audit log. A null [checkOut] means "no check-out".
  Future<void> hrEdit({
    required String id,
    required DateTime checkIn,
    required DateTime? checkOut,
    required String reason,
  }) async {
    await _client.rpc(
      'hr_edit_attendance',
      params: {
        'p_id': id,
        'p_check_in': checkIn.toUtc().toIso8601String(),
        'p_check_out': checkOut?.toUtc().toIso8601String(),
        'p_reason': reason,
      },
    );
  }
}
