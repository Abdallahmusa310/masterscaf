// lib/features/holiday/data/holiday_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

class Holiday {
  const Holiday({
    required this.name,
    required this.date,
    required this.daysAway,
  });

  final String name;

  /// Date only (UTC midnight), so formatting never shifts the day.
  final DateTime date;

  /// 0 = today, 1 = tomorrow.
  final int daysAway;
}

class HolidayRepository {
  HolidayRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  DateTime _dateOnly(String iso) {
    final d = DateTime.parse(iso);
    return DateTime.utc(d.year, d.month, d.day);
  }

  /// Nearest holiday from today on, or null. "Today" comes from the server (Africa/Cairo),
  /// not from the phone clock.
  Future<Holiday?> fetchNext() async {
    final today = (await _client.rpc('cairo_today')).toString();
    final row = await _client
        .from('holidays')
        .select('name, holiday_date')
        .gte('holiday_date', today)
        .order('holiday_date', ascending: true)
        .limit(1)
        .maybeSingle();
    if (row == null) return null;

    final date = _dateOnly(row['holiday_date'] as String);
    return Holiday(
      name: row['name'] as String,
      date: date,
      daysAway: date.difference(_dateOnly(today)).inDays,
    );
  }
}
