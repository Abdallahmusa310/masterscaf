// lib/features/reports/data/report_repository.dart
import 'package:intl/intl.dart';
import 'package:masterscaf/features/attendance/data/attendance_report_row.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ReportRepository {
  ReportRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// One row per active employee (RLS decides who is included).
  Future<List<AttendanceReportRow>> fetch(DateTime from, DateTime to) async {
    final fmt = DateFormat('yyyy-MM-dd');
    final res = await _client.rpc(
      'attendance_report',
      params: {'p_from': fmt.format(from), 'p_to': fmt.format(to)},
    );
    return (res as List)
        .map((r) => AttendanceReportRow.fromJson(r as Map<String, dynamic>))
        .toList();
  }
}
