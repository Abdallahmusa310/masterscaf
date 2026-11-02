import 'package:intl/intl.dart';
import 'package:masterscaf/features/setting/data/app_settings.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SettingsRepository {
  SettingsRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Sent to the server, so always the English locale (Arabic would print Arabic digits).
  static final _dateFormat = DateFormat('yyyy-MM-dd', 'en');

  /// Reads every column of the settings row, including the company location
  /// (office_lat, office_lng, office_radius_m).
  Future<AppSettings> fetch() async {
    final row = await _client.from('settings').select().eq('id', 1).single();
    return AppSettings.fromJson(Map<String, dynamic>.from(row));
  }

  /// HR only (RLS). The change is written to the audit log by the database.
  Future<void> save(AppSettings settings) async {
    final updated = await _client
        .from('settings')
        .update(settings.toUpdate())
        .eq('id', 1)
        .select('id');
    if ((updated as List).isEmpty) {
      throw StateError('Update blocked (no rows changed).');
    }
  }

  Future<List<Holiday>> fetchHolidays() async {
    final rows = await _client.from('holidays').select().order('holiday_date');
    return (rows as List)
        .map((r) => Holiday.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  /// HR only (RLS). A second holiday on the same date fails with code 23505.
  Future<void> addHoliday(DateTime date, String name) async {
    await _client.from('holidays').insert({
      'holiday_date': _dateFormat.format(date),
      'name': name.trim(),
    });
  }

  Future<void> deleteHoliday(String id) async {
    final deleted = await _client
        .from('holidays')
        .delete()
        .eq('id', id)
        .select('id');
    if ((deleted as List).isEmpty) {
      throw StateError('Delete blocked (no rows changed).');
    }
  }
}
