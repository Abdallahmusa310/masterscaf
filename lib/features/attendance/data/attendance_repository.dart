import 'package:intl/intl.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/features/attendance/data/device_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AttendanceRepository {
  AttendanceRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static final _dateFormat = DateFormat('yyyy-MM-dd');

  // A request must never hang forever on a weak network.
  static const _readTimeout = Duration(seconds: 15);
  static const _writeTimeout = Duration(seconds: 20);

  // attendance has two links to profiles (employee_id and edited_by),
  // so the embed needs the "!employee_id" hint.
  static const _withEmployee =
      '*, employee:profiles!employee_id(name, employee_code)';

  AttendanceRecord _toRecord(Object? row) =>
      AttendanceRecord.fromJson(Map<String, dynamic>.from(row as Map));

  /// Today's record (server date, Cairo time) or null if not checked in yet.
  Future<AttendanceRecord?> fetchToday() async {
    final rows =
        (await _client.rpc('my_today_attendance').timeout(_readTimeout))
            as List;
    if (rows.isEmpty) return null;
    return _toRecord(rows.first);
  }

  /// All rules (one per day, time, status) are enforced by the database,
  /// which also checks that this is the phone linked to the account.
  Future<AttendanceRecord> checkIn(
    double lat,
    double lng, {
    bool mocked = false,
  }) => _punch('check_in_secure', lat, lng, mocked);

  Future<AttendanceRecord> checkOut(
    double lat,
    double lng, {
    bool mocked = false,
  }) => _punch('check_out_secure', lat, lng, mocked);

  Future<AttendanceRecord> _punch(
    String function,
    double lat,
    double lng,
    bool mocked,
  ) async {
    final row = await _client
        .rpc(
          function,
          params: {
            'p_lat': lat,
            'p_lng': lng,
            'p_device_id': await DeviceService.id(),
            'p_mocked': mocked,
          },
        )
        .timeout(_writeTimeout);
    return _toRecord(row);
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
        .order('work_date', ascending: false)
        .timeout(_readTimeout);
    return (rows as List).map(_toRecord).toList();
  }

  // Supabase returns at most 1000 rows per request, so a big range is read
  // page by page.
  static const _pageSize = 1000;

  /// The most rows the HR list reads (about 120 employees for a month).
  static const rangeLimit = 5000;

  /// Everyone's records in a date range (RLS: HR all, manager their department).
  /// Returns at most [rangeLimit] rows; [truncated] tells the screen to warn.
  Future<({List<AttendanceRecord> records, bool truncated})> fetchRange(
    DateTime from,
    DateTime to,
  ) async {
    final fromText = _dateFormat.format(from);
    final toText = _dateFormat.format(to);
    final all = <AttendanceRecord>[];
    var offset = 0;

    // Reads one row past [rangeLimit], so the warning is exact.
    while (all.length <= rangeLimit) {
      final rows = await _client
          .from('attendance')
          .select(_withEmployee)
          .gte('work_date', fromText)
          .lte('work_date', toText)
          .order('work_date', ascending: false)
          .order('check_in', ascending: false)
          .order('id') // a fixed order, so pages never overlap or skip rows
          .range(offset, offset + _pageSize - 1)
          .timeout(_readTimeout);

      final page = (rows as List).map(_toRecord).toList();
      all.addAll(page);
      if (page.length < _pageSize) break;
      offset += _pageSize;
    }

    final truncated = all.length > rangeLimit;
    return (
      records: truncated ? all.sublist(0, rangeLimit) : all,
      truncated: truncated,
    );
  }

  Future<AttendanceRecord> fetchById(String id) async {
    final row = await _client
        .from('attendance')
        .select(_withEmployee)
        .eq('id', id)
        .single()
        .timeout(_readTimeout);
    return _toRecord(row);
  }

  /// HR only (checked in the database). A reason is required and the change
  /// is written to the audit log. A null [checkOut] means "no check-out".
  Future<void> hrEdit({
    required String id,
    required DateTime checkIn,
    required DateTime? checkOut,
    required String reason,
  }) async {
    await _client
        .rpc(
          'hr_edit_attendance',
          params: {
            'p_id': id,
            'p_check_in': checkIn.toUtc().toIso8601String(),
            'p_check_out': checkOut?.toUtc().toIso8601String(),
            'p_reason': reason,
          },
        )
        .timeout(_writeTimeout);
  }
}
