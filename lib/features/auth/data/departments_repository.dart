import 'package:masterscaf/core/helper/localized_name.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Department {
  const Department({required this.id, required this.name, this.nameAr});

  final String id;

  /// English name. Reports and filters use this one.
  final String name;
  final String? nameAr;

  /// The name in the current app language (what the screens show).
  String get displayName => pickName(name, nameAr);
}

class DepartmentsRepository {
  // Departments are readable before login (sign-up screen).
  Future<List<Department>> fetchAll() async {
    final rows = await Supabase.instance.client
        .from('departments')
        .select('id, name, name_ar')
        .order('name')
        .timeout(const Duration(seconds: 15));

    final list = (rows as List)
        .map(
          (r) => Department(
            id: r['id'].toString(),
            name: r['name'] as String,
            nameAr: r['name_ar'] as String?,
          ),
        )
        .toList();

    // Sorted by the name the user will read, in the current language.
    list.sort((a, b) => a.displayName.compareTo(b.displayName));
    return list;
  }
}
