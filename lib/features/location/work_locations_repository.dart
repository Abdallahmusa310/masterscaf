import 'package:masterscaf/features/location/work_location.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// HR only (RLS). Every change is written to the audit log by the database.
class WorkLocationsRepository {
  WorkLocationsRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<WorkLocation>> fetchAll() async {
    final rows = await _client.from('work_locations').select().order('name');
    return (rows as List)
        .map((r) => WorkLocation.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  /// How many employees are assigned to each location (location id -> count).
  Future<Map<String, int>> employeeCounts() async {
    final rows = await _client
        .from('profiles')
        .select('work_location_id')
        .not('work_location_id', 'is', null);
    final counts = <String, int>{};
    for (final r in rows as List) {
      final id = (r as Map)['work_location_id'] as String;
      counts[id] = (counts[id] ?? 0) + 1;
    }
    return counts;
  }

  /// A second location with the same name fails with code 23505.
  Future<void> add({
    required String name,
    required double lat,
    required double lng,
    required int radiusM,
  }) async {
    await _client.from('work_locations').insert({
      'name': name.trim(),
      'lat': lat,
      'lng': lng,
      'radius_m': radiusM,
    });
  }

  Future<void> update(
    String id, {
    required String name,
    required double lat,
    required double lng,
    required int radiusM,
  }) async {
    final updated = await _client
        .from('work_locations')
        .update({
          'name': name.trim(),
          'lat': lat,
          'lng': lng,
          'radius_m': radiusM,
        })
        .eq('id', id)
        .select('id');
    if ((updated as List).isEmpty) {
      throw StateError('Update blocked (no rows changed).');
    }
  }

  /// Employees assigned to it go back to the company location (on delete set null).
  Future<void> delete(String id) async {
    final deleted = await _client
        .from('work_locations')
        .delete()
        .eq('id', id)
        .select('id');
    if ((deleted as List).isEmpty) {
      throw StateError('Delete blocked (no rows changed).');
    }
  }

  /// The location assigned to one employee (null = the company location from Settings).
  Future<String?> assignedLocationId(String employeeId) async {
    final row = await _client
        .from('profiles')
        .select('work_location_id')
        .eq('id', employeeId)
        .single();
    return row['work_location_id'] as String?;
  }

  /// HR only (RLS). [locationId] null sends the employee back to the company location.
  Future<void> assign(String employeeId, String? locationId) async {
    final updated = await _client
        .from('profiles')
        .update({'work_location_id': locationId})
        .eq('id', employeeId)
        .select('id');
    if ((updated as List).isEmpty) {
      throw StateError('Update blocked (no rows changed).');
    }
  }
}
