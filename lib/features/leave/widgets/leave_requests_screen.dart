import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/SharedTextFeild.dart';
import 'package:masterscaf/core/widgets/app_page.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';
import 'package:masterscaf/features/auth/data/auth_session.dart';
import 'package:masterscaf/features/leave/data/leave_models.dart';
import 'package:masterscaf/features/leave/data/leave_repository.dart';

/// Leave requests to review. HR sees everyone's, a manager sees their department's.
/// Used as the Requests tab (manager) and as a pushed page (HR).
class LeaveRequestsScreen extends StatefulWidget {
  const LeaveRequestsScreen({
    super.key,
    required this.basePath,
    this.showBack = false,
  });

  /// Where details open, e.g. /hr/leave or /manager/requests.
  final String basePath;
  final bool showBack;

  @override
  State<LeaveRequestsScreen> createState() => _LeaveRequestsScreenState();
}

class _LeaveRequestsScreenState extends State<LeaveRequestsScreen> {
  final _repo = LeaveRepository();

  List<LeaveRequest> _requests = [];
  bool _loading = true;
  String? _error;

  String _query = '';
  String _filter = 'review'; // review | approved | rejected | all

  /// The stage this user decides: HR is step 1, the manager is step 2.
  String get _reviewStatus => AuthSession.instance.role == AppRole.manager
      ? 'pending_manager'
      : 'pending_hr';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final list = await _repo.fetchReviewable();
      if (!mounted) return;
      setState(() {
        _requests = list;
        _error = null;
      });
    } catch (e) {
      debugPrint('LEAVE REQUESTS ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(LeaveRequest r) async {
    await context.push('${widget.basePath}/${r.id}');
    if (mounted) _load(silent: true); // it may have been decided
  }

  bool _matchesFilter(LeaveRequest r) => switch (_filter) {
    'review' => r.status == _reviewStatus,
    'approved' => r.status == 'approved',
    'rejected' => r.status == 'rejected',
    _ => true,
  };

  List<LeaveRequest> get _visible {
    final q = _query.trim().toLowerCase();
    return _requests
        .where(_matchesFilter)
        .where(
          (r) =>
              q.isEmpty ||
              (r.employeeName ?? '').toLowerCase().contains(q) ||
              (r.employeeCode ?? '').toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      showBack: widget.showBack,
      onRefresh: () => _load(silent: true),
      children: _content(),
    );
  }

  List<Widget> _content() {
    if (_loading && _requests.isEmpty) {
      return [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 64.h),
          child: const Center(
            child: CircularProgressIndicator(color: Appcolors.orange),
          ),
        ),
      ];
    }
    if (_error != null && _requests.isEmpty) {
      return [
        ErrorBanner(message: _error!),
        TextButton(
          onPressed: _load,
          child: Text('Retry', style: AppText.link),
        ),
      ];
    }

    final toReview = _requests.where((r) => r.status == _reviewStatus).length;
    final visible = _visible;

    return [
      Text('Leave requests', style: AppText.h1),
      SizedBox(height: 12.h),
      SharedTextFeild(
        hintText: 'Search name or ID',
        textcolor: Appcolors.black,
        prefix: const Icon(Icons.search, color: Appcolors.hint),
        onChanged: (v) => setState(() => _query = v),
      ),
      SizedBox(height: 10.h),
      Wrap(
        spacing: 8.w,
        children: [
          _chip('To review ($toReview)', 'review'),
          _chip('Approved', 'approved'),
          _chip('Rejected', 'rejected'),
          _chip('All', 'all'),
        ],
      ),
      if (_error != null) ...[
        SizedBox(height: 8.h),
        ErrorBanner(message: _error!),
      ],
      SizedBox(height: 12.h),
      if (visible.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(vertical: 32.h),
          child: Center(
            child: Text(
              _filter == 'review'
                  ? 'No requests waiting for your decision.'
                  : 'No matching requests.',
              style: AppText.secondary,
            ),
          ),
        )
      else
        for (final r in visible) ...[_item(r), SizedBox(height: 8.h)],
    ];
  }

  Widget _chip(String label, String value) => ChoiceChip(
    label: Text(label, style: AppText.badge),
    selected: _filter == value,
    showCheckmark: false,
    backgroundColor: Appcolors.white,
    selectedColor: Appcolors.orange.withValues(alpha: 0.25),
    side: const BorderSide(color: Appcolors.border),
    onSelected: (_) => setState(() => _filter = value),
  );

  Widget _item(LeaveRequest r) {
    final radius = BorderRadius.circular(14.r);
    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => _open(r),
        child: Padding(
          padding: EdgeInsets.all(14.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(r.employeeName ?? '—', style: AppText.bodyBold),
                  ),
                  StatusBadge(info: leaveStaffStatusInfo(r.status)),
                ],
              ),
              SizedBox(height: 2.h),
              Text(
                '${r.employeeCode ?? 'No ID'} · ${leaveRangeLabel(r.startDate, r.endDate)}',
                style: AppText.caption,
              ),
              SizedBox(height: 4.h),
              Text(
                '${r.days} ${r.days == 1 ? 'day' : 'days'} · ${r.comment}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.secondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
