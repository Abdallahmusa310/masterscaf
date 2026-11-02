import 'package:intl/intl.dart';
import 'package:masterscaf/features/leave/data/leave_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LeaveRepository {
  LeaveRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static final _dateFormat = DateFormat('yyyy-MM-dd', 'en');

  // Who it belongs to (the embed hint avoids ambiguity with other profile links).
  static const _withEmployee =
      '*, employee:profiles!employee_id(name, employee_code)';

  // One request + who it belongs to + its approval steps.
  // is_auto = the manager step was passed by the database job (nobody decided).
  static const _detailsSelect =
      '*, employee:profiles!employee_id(name, employee_code), '
      'approvals:leave_approvals(step, decision, note, decided_at, is_auto)';

  /// MY current year balance (pending days are reserved).
  Future<LeaveBalance> fetchBalance() async {
    final rows = await _client.rpc('my_leave_balance') as List;
    if (rows.isEmpty) throw StateError('No leave balance returned.');
    return LeaveBalance.fromJson(Map<String, dynamic>.from(rows.first as Map));
  }

  /// One employee's current year balance. The database only answers for
  /// the employee themselves, HR, or the manager of their department.
  Future<LeaveBalance> fetchBalanceOf(String employeeId) async {
    final rows =
        await _client.rpc(
              'leave_balance_of',
              params: {'p_employee': employeeId},
            )
            as List;
    if (rows.isEmpty) throw PostgrestException(message: 'FORBIDDEN');
    return LeaveBalance.fromJson(Map<String, dynamic>.from(rows.first as Map));
  }

  /// One employee's requests. The explicit employee_id filter matters: HR and
  /// managers can read many people's requests, the filter picks whose.
  Future<List<LeaveRequest>> fetchOf(String employeeId) async {
    final rows = await _client
        .from('leave_requests')
        .select()
        .eq('employee_id', employeeId)
        .order('start_date', ascending: false)
        .limit(100);
    return (rows as List)
        .map((r) => LeaveRequest.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  /// MY requests.
  Future<List<LeaveRequest>> fetchMine() =>
      fetchOf(_client.auth.currentUser!.id);

  /// Requests the signed-in user may review. RLS decides who is returned:
  /// HR sees everyone's except those still waiting for the manager, a manager
  /// sees their department's.
  Future<List<LeaveRequest>> fetchReviewable() async {
    final rows = await _client
        .from('leave_requests')
        .select(_withEmployee)
        .order('created_at', ascending: false)
        .limit(200);
    return (rows as List)
        .map((r) => LeaveRequest.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  /// How many requests are in [status] (e.g. 'pending_hr'), for the dashboard badge.
  Future<int> countByStatus(String status) async {
    final rows = await _client
        .from('leave_requests')
        .select('id')
        .eq('status', status);
    return (rows as List).length;
  }

  Future<LeaveRequest> fetchById(String id) async {
    final row = await _client
        .from('leave_requests')
        .select(_detailsSelect)
        .eq('id', id)
        .single();
    return LeaveRequest.fromJson(Map<String, dynamic>.from(row));
  }

  /// Working days between two dates (weekends and holidays are not counted).
  Future<int> previewDays(DateTime start, DateTime end) async {
    final result = await _client.rpc(
      'count_leave_days',
      params: {
        'p_start': _dateFormat.format(start),
        'p_end': _dateFormat.format(end),
      },
    );
    return (result as num).toInt();
  }

  /// All rules (balance, overlap, one year, comment) are enforced by the database.
  Future<void> submit({
    required DateTime start,
    required DateTime end,
    required String comment,
  }) async {
    await _client.rpc(
      'submit_leave',
      params: {
        'p_start': _dateFormat.format(start),
        'p_end': _dateFormat.format(end),
        'p_comment': comment,
      },
    );
  }

  /// Allowed only while the request is still pending.
  Future<void> cancel(String requestId) async {
    await _client.rpc('cancel_leave', params: {'p_request_id': requestId});
  }

  /// The department manager (step 1) or HR (step 2). The database checks who
  /// may decide, the order, the balance, and that a rejection has a note.
  Future<void> decide({
    required String requestId,
    required bool approve,
    String? note,
  }) async {
    await _client.rpc(
      'decide_leave',
      params: {
        'p_request_id': requestId,
        'p_decision': approve ? 'approved' : 'rejected',
        'p_note': note,
      },
    );
  }
}
