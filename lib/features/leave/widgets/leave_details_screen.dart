import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/Sharedboutton.dart';
import 'package:masterscaf/core/widgets/SharedTextFeild.dart';
import 'package:masterscaf/core/widgets/app_page.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';
import 'package:masterscaf/features/auth/data/auth_session.dart';
import 'package:masterscaf/features/leave/data/leave_models.dart';
import 'package:masterscaf/features/leave/data/leave_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum _StepState { done, rejected, waiting, idle }

class _Step {
  const _Step(this.title, this.subtitle, this.state);

  final String title;
  final String subtitle;
  final _StepState state;
}

/// One leave request. The owner can cancel it while pending; the department
/// manager (step 1) and HR (step 2) can approve or reject it when it is their turn.
/// The buttons are only a convenience: the database enforces who may do what.
class LeaveDetailsScreen extends StatefulWidget {
  const LeaveDetailsScreen({super.key, required this.id});

  final String id;

  @override
  State<LeaveDetailsScreen> createState() => _LeaveDetailsScreenState();
}

class _LeaveDetailsScreenState extends State<LeaveDetailsScreen> {
  final _repo = LeaveRepository();
  static final _stamp = DateFormat('d MMM, hh:mm a');

  LeaveRequest? _request;
  bool _loading = true;
  String? _error;
  bool _busy = false;

  String? get _uid => Supabase.instance.client.auth.currentUser?.id;

  bool _isOwn(LeaveRequest r) => r.employeeId == _uid;

  /// It is my turn to decide (manager on step 1, HR on step 2, never on my own request).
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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await _repo.fetchById(widget.id);
      if (!mounted) return;
      setState(() => _request = r);
    } catch (e) {
      debugPrint('LEAVE DETAILS ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Cancel this request?', style: AppText.title),
        content: Text(
          'Your leave balance will be released.',
          style: AppText.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Keep it', style: AppText.link),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Cancel request',
              style: AppText.link.copyWith(color: Appcolors.error),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;

    await _run(() => _repo.cancel(widget.id), done: 'Request cancelled');
  }

  Future<void> _approve(LeaveRequest r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Approve this request?', style: AppText.title),
        content: Text(
          '${r.employeeName ?? 'The employee'}: ${r.days} '
          '${r.days == 1 ? 'working day' : 'working days'}.',
          style: AppText.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: AppText.link),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Approve', style: AppText.link),
          ),
        ],
      ),
    );
    if (ok != true) return;

    await _run(
      () => _repo.decide(requestId: r.id, approve: true),
      done: 'Request approved',
    );
  }

  Future<void> _reject(LeaveRequest r) async {
    final note = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Appcolors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => const _RejectSheet(),
    );
    if (note == null) return;

    await _run(
      () => _repo.decide(requestId: r.id, approve: false, note: note),
      done: 'Request rejected',
    );
  }

  /// Runs an action, shows the result, and reloads (the request may have changed).
  Future<void> _run(
    Future<void> Function() action, {
    required String done,
  }) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
    } catch (e) {
      debugPrint('LEAVE ACTION ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mapError(e))));
    } finally {
      await _load();
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Submitted -> Department manager (only when the request needs one) -> HR review.
  /// Each stage is read from the approvals, so old requests that HR reviewed first
  /// are still shown correctly.
  List<_Step> _steps(LeaveRequest r) {
    final hr = r.approvalFor('hr');
    final mgr = r.approvalFor('manager');
    final cancelled = r.status == 'cancelled';
    final rejected = r.status == 'rejected';

    String decided(LeaveApproval a) {
      final label = a.decision == 'approved' ? 'Approved' : 'Rejected';
      return '$label · ${_stamp.format(a.decidedAt)}';
    }

    _Step stage(
      String title,
      LeaveApproval? approval, {
      required bool myTurn,
      required String waitingText,
      required String idleText,
    }) {
      if (approval != null) {
        return _Step(
          title,
          decided(approval),
          approval.decision == 'approved'
              ? _StepState.done
              : _StepState.rejected,
        );
      }
      if (cancelled) {
        return _Step(title, 'Cancelled before review', _StepState.idle);
      }
      if (rejected) return _Step(title, 'Not reached', _StepState.idle);
      if (myTurn) return _Step(title, waitingText, _StepState.waiting);
      return _Step(title, idleText, _StepState.idle);
    }

    return [
      _Step('Submitted', _stamp.format(r.createdAt), _StepState.done),
      if (r.needsManager)
        stage(
          'Department manager',
          mgr,
          myTurn: r.status == 'pending_manager',
          waitingText: 'Waiting for the department manager',
          idleText: 'After HR review',
        ),
      stage(
        'HR review',
        hr,
        myTurn: r.status == 'pending_hr',
        waitingText: 'Waiting for HR',
        idleText: 'After the manager review',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(showBack: true, children: _content());
  }

  List<Widget> _content() {
    if (_loading && _request == null) {
      return [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 64.h),
          child: const Center(
            child: CircularProgressIndicator(color: Appcolors.orange),
          ),
        ),
      ];
    }
    if (_error != null && _request == null) {
      return [
        ErrorBanner(message: _error!),
        TextButton(
          onPressed: _load,
          child: Text('Retry', style: AppText.link),
        ),
      ];
    }

    final r = _request!;
    final own = _isOwn(r);
    final rejection = r.approvals
        .where((a) => a.decision == 'rejected')
        .firstOrNull;

    return [
      if (r.employeeName != null) ...[
        Text(r.employeeName!, style: AppText.title),
        Text(r.employeeCode ?? 'No ID', style: AppText.caption),
        SizedBox(height: 8.h),
      ],
      Text(leaveRangeLabel(r.startDate, r.endDate), style: AppText.h2),
      SizedBox(height: 4.h),
      Text(
        '${r.days} ${r.days == 1 ? 'working day' : 'working days'}',
        style: AppText.secondary,
      ),
      SizedBox(height: 8.h),
      Align(
        alignment: AlignmentDirectional.centerStart,
        // The owner sees 3 simple states; HR and managers see the real stage.
        child: StatusBadge(
          info: own
              ? leaveStatusInfo(r.status)
              : leaveStaffStatusInfo(r.status),
        ),
      ),
      SizedBox(height: 16.h),
      _card([
        Text('Comment', style: AppText.caption),
        SizedBox(height: 4.h),
        Text(r.comment, style: AppText.body),
      ]),
      if (rejection != null &&
          rejection.note != null &&
          rejection.note!.isNotEmpty) ...[
        SizedBox(height: 12.h),
        ErrorBanner(message: 'Reason: ${rejection.note}'),
      ],
      SizedBox(height: 12.h),
      _card([
        Text('Progress', style: AppText.title),
        SizedBox(height: 8.h),
        for (final s in _steps(r)) _stepRow(s),
      ]),
      if (_canDecide(r)) ...[
        SizedBox(height: 16.h),
        Sharedboutton(
          text: 'Approve',
          color: Appcolors.orange,
          width: double.infinity,
          height: 52.h,
          fontsize: 16.sp,
          isLoading: _busy,
          onTap: () => _approve(r),
        ),
        SizedBox(height: 10.h),
        Sharedboutton(
          text: 'Reject',
          color: Appcolors.white,
          bordercolor: Appcolors.error,
          colortext: Appcolors.error,
          width: double.infinity,
          height: 48.h,
          fontsize: 15.sp,
          onTap: _busy ? null : () => _reject(r),
        ),
      ] else if (r.isPending && own) ...[
        SizedBox(height: 16.h),
        Sharedboutton(
          text: 'Cancel request',
          color: Appcolors.white,
          bordercolor: Appcolors.error,
          colortext: Appcolors.error,
          width: double.infinity,
          height: 48.h,
          fontsize: 15.sp,
          isLoading: _busy,
          loaderColor: Appcolors.orange,
          onTap: _cancel,
        ),
      ],
    ];
  }

  Widget _card(List<Widget> children) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(16.w),
    decoration: BoxDecoration(
      color: Appcolors.white,
      borderRadius: BorderRadius.circular(14.r),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget _stepRow(_Step s) {
    final (icon, color) = switch (s.state) {
      _StepState.done => (Icons.check_circle, Appcolors.successFg),
      _StepState.rejected => (Icons.cancel, Appcolors.errorFg),
      _StepState.waiting => (Icons.hourglass_top, Appcolors.warningFg),
      _StepState.idle => (Icons.radio_button_unchecked, Appcolors.hint),
    };
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22.sp),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.title, style: AppText.bodyBold),
                Text(s.subtitle, style: AppText.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks for the rejection note (required) and returns it, or null if dismissed.
class _RejectSheet extends StatefulWidget {
  const _RejectSheet();

  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<_RejectSheet> {
  final _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final note = _note.text.trim();
    if (note.isEmpty) {
      setState(() => _error = 'A note is required when rejecting.');
      return;
    }
    Navigator.pop(context, note);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Reject request', style: AppText.title),
            SizedBox(height: 4.h),
            Text('The employee will see your note.', style: AppText.caption),
            SizedBox(height: 16.h),
            SharedTextFeild(
              controller: _note,
              hintText: 'Reason (required)',
              textcolor: Appcolors.black,
              minLines: 3,
              maxLines: 5,
            ),
            if (_error != null) ...[
              SizedBox(height: 8.h),
              Text(
                _error!,
                style: AppText.caption.copyWith(color: Appcolors.errorFg),
              ),
            ],
            SizedBox(height: 16.h),
            Sharedboutton(
              text: 'Reject',
              color: Appcolors.error,
              width: double.infinity,
              height: 52.h,
              fontsize: 16.sp,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
