import 'package:masterscaf/features/audit/data/audit_entry.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuditRepository {
  AuditRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const limit = 200;

  /// HR only (RLS). Latest [limit] entries, optionally one entity and a start time.
  Future<({List<AuditEntry> entries, bool truncated})> fetch({
    String? entity,
    DateTime? since,
  }) async {
    var query = _client.from('audit_log').select();
    if (entity != null) query = query.eq('entity', entity);
    if (since != null) {
      query = query.gte('created_at', since.toUtc().toIso8601String());
    }
    final rows =
        (await query.order('created_at', ascending: false).limit(limit) as List)
            .map((r) => Map<String, dynamic>.from(r as Map))
            .toList();

    final names = await _loadNames(rows);
    final entries = rows.map((r) => buildAuditEntry(r, names)).toList();
    return (entries: entries, truncated: rows.length >= limit);
  }

  Future<AuditNames> _loadNames(List<Map<String, dynamic>> rows) async {
    final personIds = <String>{};
    for (final r in rows) {
      final actor = r['actor_id'];
      if (actor != null) personIds.add('$actor');
      for (final side in [r['before'], r['after']]) {
        if (side is Map) {
          for (final key in ['employee_id', 'manager_id']) {
            final id = side[key];
            if (id != null) personIds.add('$id');
          }
        }
      }
    }

    final people = <String, String>{};
    if (personIds.isNotEmpty) {
      final profiles = await _client
          .from('profiles')
          .select('id, name')
          .inFilter('id', personIds.toList());
      for (final p in profiles as List) {
        people['${p['id']}'] = p['name'] as String;
      }
    }

    final departments = <String, String>{};
    final deptRows = await _client.from('departments').select('id, name');
    for (final d in deptRows as List) {
      departments['${d['id']}'] = d['name'] as String;
    }

    return AuditNames(people: people, departments: departments);
  }
}
