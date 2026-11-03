import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/leave/data/leave_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// HR dashboard card: leave requests waiting for HR, opens the requests list.
class PendingLeaveTile extends StatefulWidget {
  const PendingLeaveTile({super.key});

  @override
  State<PendingLeaveTile> createState() => _PendingLeaveTileState();
}

class _PendingLeaveTileState extends State<PendingLeaveTile> {
  final _repo = LeaveRepository();

  int? _count;

  @override
  void initState() {
    super.initState();
    _loadCount();
  }

  Future<void> _loadCount() async {
    try {
      final n = await _repo.countByStatus('pending_hr');
      if (mounted) setState(() => _count = n);
    } catch (e) {
      debugPrint('PENDING LEAVE COUNT ERROR: ${e.runtimeType} -> $e');
      // The count is cosmetic: the tile still opens the list.
    }
  }

  Future<void> _open() async {
    await context.push(AppConstants.hrLeave);
    if (mounted) _loadCount(); // decisions may have changed the count
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14.r);
    final count = _count;
    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: _open,
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: Row(
            children: [
              const Icon(Icons.beach_access_outlined, color: Appcolors.orange),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(LocaleKeys.leave_requests_title),
                      style: AppText.bodyBold,
                    ),
                    Text(
                      count == null
                          ? context.tr(LocaleKeys.leave_tile_hint)
                          : count == 0
                          ? context.tr(LocaleKeys.leave_tile_none)
                          : context.tr(
                              LocaleKeys.leave_tile_waiting,
                              namedArgs: {'count': '$count'},
                            ),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              if (count != null && count > 0)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: Appcolors.orange,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$count',
                    style: AppText.badge.copyWith(color: Appcolors.white),
                  ),
                ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
