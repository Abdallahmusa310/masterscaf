import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/app_page.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/leave/data/leave_models.dart';
import 'package:masterscaf/features/leave/data/leave_repository.dart';
import 'package:masterscaf/features/leave/widgets/leave_balance_card.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// My leave: balance + my requests. Used as the Leave tab (employee)
/// and as a pushed page "My leave" (manager and HR).
class LeaveScreen extends StatefulWidget {
  const LeaveScreen({super.key, required this.basePath, this.showBack = false});

  /// Where this area lives, e.g. /employee/leave or /my/leave.
  final String basePath;
  final bool showBack;

  @override
  State<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<LeaveScreen> {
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

  /// [silent] keeps the content on screen (pull-to-refresh).
  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final balance = await _repo.fetchBalance();
      final requests = await _repo.fetchMine();
      if (!mounted) return;
      setState(() {
        _balance = balance;
        _requests = requests;
        _error = null;
      });
    } catch (e) {
      debugPrint('LEAVE ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openNew() async {
    await context.push('${widget.basePath}/new');
    if (mounted) _load(silent: true); // a request may have been added
  }

  Future<void> _openDetails(LeaveRequest r) async {
    await context.push('${widget.basePath}/${r.id}');
    if (mounted) _load(silent: true); // it may have been cancelled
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
    if (_loading && _balance == null) {
      return [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 64.h),
          child: const Center(
            child: CircularProgressIndicator(color: Appcolors.orange),
          ),
        ),
      ];
    }
    if (_error != null && _balance == null) {
      return [
        ErrorBanner(message: _error!),
        TextButton(
          onPressed: _load,
          child: Text(context.tr(LocaleKeys.common_retry), style: AppText.link),
        ),
      ];
    }

    return [
      Text(context.tr(LocaleKeys.leave_title), style: AppText.h1),
      SizedBox(height: 12.h),
      LeaveBalanceCard(balance: _balance!),
      SizedBox(height: 12.h),
      Sharedboutton(
        text: context.tr(LocaleKeys.leave_new_request),
        color: Appcolors.orange,
        width: double.infinity,
        height: 52.h,
        fontsize: 16.sp,
        onTap: _openNew,
      ),
      if (_error != null) ...[
        SizedBox(height: 12.h),
        ErrorBanner(message: _error!),
      ],
      SizedBox(height: 20.h),
      Text(context.tr(LocaleKeys.leave_my_requests), style: AppText.title),
      SizedBox(height: 8.h),
      if (_requests.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(vertical: 24.h),
          child: Center(
            child: Text(
              context.tr(LocaleKeys.leave_no_requests_yet),
              style: AppText.secondary,
            ),
          ),
        )
      else
        for (final r in _requests) ...[_item(r), SizedBox(height: 8.h)],
    ];
  }

  Widget _item(LeaveRequest r) {
    final radius = BorderRadius.circular(14.r);
    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => _openDetails(r),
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
                  StatusBadge(info: leaveStatusInfo(r.status)),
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
