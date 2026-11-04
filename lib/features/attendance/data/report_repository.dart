// lib/features/reports/data/report_repository.dart
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:masterscaf/features/attendance/data/attendance_detail_row.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ReportRepository {
  ReportRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  // Supabase truncates silently at 1000 rows per request, so page it.
  static const _pageSize = 1000;

  /// One row per active employee per day (RLS decides who is included).
  Future<List<AttendanceDetailRow>> fetchDetail(
    DateTime from,
    DateTime to,
  ) async {
    final fmt = DateFormat('yyyy-MM-dd');
    final params = {'p_from': fmt.format(from), 'p_to': fmt.format(to)};
    final all = <AttendanceDetailRow>[];
    var offset = 0;

    while (true) {
      final res = await _client
          .rpc('attendance_detail_report', params: params)
          .range(offset, offset + _pageSize - 1);
      final page = (res as List)
          .map((r) => AttendanceDetailRow.fromJson(r as Map<String, dynamic>))
          .toList();
      all.addAll(page);
      if (page.length < _pageSize) break;
      offset += _pageSize;
    }

    debugPrint('REPORT rows fetched: ${all.length}');
    return all;
  }
}
