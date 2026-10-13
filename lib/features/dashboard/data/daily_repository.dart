import 'package:intl/intl.dart';
import 'package:masterscaf/features/dashboard/data/daily_row.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DailyRepository {
  DailyRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// RLS decides who is returned: HR sees everyone, a manager sees their
  /// department (and themselves), an employee only themselves.
  Future<List<DailyRow>> fetchDay(DateTime day) async {
    final rows =
        await _client.rpc(
              'get_daily_attendance',
              params: {'p_date': DateFormat('yyyy-MM-dd').format(day)},
            )
            as List;
    final list = rows
        .map((r) => DailyRow.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }
}
