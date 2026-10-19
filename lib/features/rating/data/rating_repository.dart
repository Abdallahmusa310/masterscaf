// lib/features/rating/data/rating_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

class EmployeeRating {
  const EmployeeRating({required this.rating, required this.updatedAt});

  final int rating;
  final DateTime updatedAt;
}

class RatingRepository {
  RatingRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// HR and managers can read other people's rows by RLS, so the id filter is required.
  Future<EmployeeRating?> fetchOf(String employeeId) async {
    final row = await _client
        .from('employee_ratings')
        .select('rating, updated_at')
        .eq('employee_id', employeeId)
        .maybeSingle();
    if (row == null) return null;
    return EmployeeRating(
      rating: (row['rating'] as num).toInt(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
    );
  }

  Future<EmployeeRating?> fetchMine() => fetchOf(_client.auth.currentUser!.id);

  /// True only for the active manager of this employee's department.
  Future<bool> canRate(String employeeId) async {
    final res = await _client.rpc(
      'can_rate_employee',
      params: {'p_employee': employeeId},
    );
    return res == true;
  }

  Future<void> rate(String employeeId, int value) async {
    await _client.rpc(
      'rate_employee',
      params: {'p_employee': employeeId, 'p_rating': value},
    );
  }

  Future<void> delete(String employeeId) async {
    await _client.rpc('delete_rating', params: {'p_employee': employeeId});
  }
}
