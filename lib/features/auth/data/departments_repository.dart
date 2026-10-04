// lib/features/auth/data/departments_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

class Department {
  const Department({required this.id, required this.name});

  final String id;
  final String name;
}

class DepartmentsRepository {
  // Assumed columns: departments.id, departments.name (departments are readable before login)
  Future<List<Department>> fetchAll() async {
    final rows = await Supabase.instance.client
        .from('departments')
        .select('id, name')
        .order('name');

    return (rows as List)
        .map(
          (r) => Department(id: r['id'].toString(), name: r['name'] as String),
        )
        .toList();
  }
}
