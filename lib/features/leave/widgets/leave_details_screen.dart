import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/app_page.dart';
import 'package:masterscaf/core/widgets/confirm_dialog.dart';
import 'package:masterscaf/core/widgets/page_states.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';
import 'package:masterscaf/features/auth/data/auth_session.dart';
import 'package:masterscaf/features/leave/data/leave_models.dart';
import 'package:masterscaf/features/leave/data/leave_repository.dart';
import 'package:masterscaf/features/leave/widgets/details/leave_actions.dart';
import 'package:masterscaf/features/leave/widgets/details/leave_card.dart';
import 'package:masterscaf/features/leave/widgets/details/leave_header.dart';
import 'package:masterscaf/features/leave/widgets/details/leave_progress_card.dart';
import 'package:masterscaf/features/leave/widgets/details/reject_sheet.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// One leave request. The owner can cancel it while pending; the department
/// manager (step 1) and HR (step 2) can approve or reject it when it is their
/// turn. The buttons are only a convenience: the database enforces who may do
/// what. This screen loads the request and runs the actions; the rest is in
/// the `details/` widgets.
class LeaveDetailsScreen extends StatefulWidget {
  const LeaveDetailsScreen({super.key, required this.id});

  final String id;

  @override
  State<LeaveDetailsScreen> createState() => _LeaveDetailsScreenState();
}

class _LeaveDetailsScreenState extends State<LeaveDetailsScreen> {
  final _repo = LeaveRepository();

  LeaveRequest? _request;
  bool _loading = true;
  String? _error;
  bool _busy = false;

  String? get _uid => Supabase.instance.client.auth.currentUser?.id;

  bool _isOwn(LeaveRequest r) => r.employeeId == _uid;

  /// It is my turn to decide (manager on step 1, HR on step 2,
  /// never on my own request).
  bool _canDecide(LeaveRequest r) {
    if (_isOwn(r)) return false;
    final role = AuthSession.instance.role;
    return (role == AppRole.hr && r.status == 'pending_hr') ||
        (role == AppRole.manager && r.status == 'pending_manager');
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// [silent] re-reads the request without a spinner or an error screen
  /// (used after an action, when the old data is still on the screen).
  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final r = await _repo.fetchById(widget.id);
      if (!mounted) return;
      setState(() => _request = r);
    } catch (e) {
      debugPrint('LEAVE DETAILS ERROR: ${e.runtimeType} -> $e');
      if (mounted && !silent) setState(() => _error = mapError(e));
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _cancel() async {
    if (_busy) return;
    final ok = await showConfirmDialog(
      context,
      title: context.tr(LocaleKeys.leave_cancel_title),
      message: context.tr(LocaleKeys.leave_cancel_message),
      confirmText: context.tr(LocaleKeys.leave_cancel_request),
      cancelText: context.tr(LocaleKeys.leave_keep_it),
      destructive: true,
    );
    if (!ok || !mounted) return;

    await _run(
      () => _repo.cancel(widget.id),
      done: context.tr(LocaleKeys.leave_request_cancelled),
    );
  }

  Future<void> _approve(LeaveRequest r) async {
    if (_busy) return;
    final ok = await showConfirmDialog(
      context,
      title: context.tr(LocaleKeys.leave_approve_title),
      message: context.tr(
        LocaleKeys.leave_approve_message,
        namedArgs: {
          'name': r.employeeName ?? context.tr(LocaleKeys.leave_the_employee),
          'days': LocaleKeys.leave_working_days.plural(r.days),
        },
      ),
      confirmText: context.tr(LocaleKeys.leave_approve),
    );
    if (!ok || !mounted) return;

    await _run(
      () => _repo.decide(requestId: r.id, approve: true),
      done: context.tr(LocaleKeys.leave_request_approved),
    );
  }

  Future<void> _reject(LeaveRequest r) async {
    if (_busy) return;
    final note = await showRejectSheet(context);
    if (note == null || !mounted) return;

    await _run(
      () => _repo.decide(requestId: r.id, approve: false, note: note),
      done: context.tr(LocaleKeys.leave_request_rejected),
    );
  }

  /// Runs an action, shows the result, and re-reads the request
  /// (it may have changed, e.g. someone else decided first).
  Future<void> _run(
    Future<void> Function() action, {
    required String done,
  }) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      _snack(done);
    } catch (e) {
      debugPrint('LEAVE ACTION ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      _snack(mapError(e));
    } finally {
      await _load(silent: true);
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(showBack: true, children: _content());
  }

  List<Widget> _content() {
    if (_loading && _request == null) return const [PageLoading()];
    if (_error != null && _request == null) {
      return [PageError(message: _error!, onRetry: _load)];
    }

    final r = _request!;
    final own = _isOwn(r);
    final canDecide = _canDecide(r);
    final canCancel = r.isPending && own;
    final note = r.approvals
        .where((a) => a.decision == 'rejected')
        .firstOrNull
        ?.note;

    return [
      LeaveHeader(request: r, own: own),
      SizedBox(height: 16.h),
      LeaveCard(
        children: [
          Text(context.tr(LocaleKeys.leave_comment), style: AppText.caption),
          SizedBox(height: 4.h),
          Text(r.comment, style: AppText.body),
        ],
      ),
      if (note != null && note.isNotEmpty) ...[
        SizedBox(height: 12.h),
        ErrorBanner(
          message: context.tr(
            LocaleKeys.leave_reason,
            namedArgs: {'note': note},
          ),
        ),
      ],
      SizedBox(height: 12.h),
      LeaveProgressCard(request: r),
      if (canDecide || canCancel) ...[
        SizedBox(height: 16.h),
        LeaveActions(
          canDecide: canDecide,
          busy: _busy,
          onApprove: () => _approve(r),
          onReject: () => _reject(r),
          onCancel: _cancel,
        ),
      ],
    ];
  }
}
