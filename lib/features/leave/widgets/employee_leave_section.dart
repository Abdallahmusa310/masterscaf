import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/leave/data/leave_models.dart';
import 'package:masterscaf/features/leave/data/leave_repository.dart';
import 'package:masterscaf/features/leave/widgets/leave_balance_card.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// One employee's leave for HR and managers: balance + all their requests.
/// Put it inside a scrolling parent (it does not scroll by itself).
class EmployeeLeaveSection extends StatefulWidget {
  const EmployeeLeaveSection({
    super.key,
    required this.employeeId,
    required this.onOpen,
  });

  final String employeeId;

  /// Opens a request (a push). The section reloads when you come back,
  /// because the request may have been decided meanwhile.
  final Future<Object?> Function(LeaveRequest request) onOpen;

  @override
  State<EmployeeLeaveSection> createState() => _EmployeeLeaveSectionState();
}

class _EmployeeLeaveSectionState extends State<EmployeeLeaveSection> {
  final _repo = LeaveRepository();

  LeaveBalance? _balance;
  List<LeaveRequest> _requests = [];
  bool _loading = true;
  String? _error;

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
      final balance = await _repo.fetchBalanceOf(widget.employeeId);
      final requests = await _repo.fetchOf(widget.employeeId);
      if (!mounted) return;
      setState(() {
        _balance = balance;
        _requests = requests;
        _error = null;
      });
    } catch (e) {
      debugPrint('EMPLOYEE LEAVE ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(LeaveRequest r) async {
    await widget.onOpen(r);
    if (mounted) _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 24.h),
        child: const Center(
          child: CircularProgressIndicator(color: Appcolors.orange),
        ),
      );
    }
    if (_error != null) {
      return Column(
        children: [
          ErrorBanner(message: _error!),
          TextButton(
            onPressed: _load,
            child: Text(
              context.tr(LocaleKeys.common_retry),
              style: AppText.link,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LeaveBalanceCard(balance: _balance!),
        SizedBox(height: 12.h),
        if (_requests.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 16.h),
            child: Center(
              child: Text(
                context.tr(LocaleKeys.leave_no_requests),
                style: AppText.secondary,
              ),
            ),
          )
        else
          for (final r in _requests) ...[_item(r), SizedBox(height: 8.h)],
      ],
    );
  }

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
                    child: Text(
                      leaveRangeLabel(r.startDate, r.endDate),
                      style: AppText.bodyBold,
                    ),
                  ),
                  StatusBadge(info: leaveStaffStatusInfo(r.status)),
                ],
              ),
              SizedBox(height: 4.h),
              Text(
                LocaleKeys.leave_days.plural(r.days),
                style: AppText.secondary,
              ),
              SizedBox(height: 2.h),
              Text(
                r.comment,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
