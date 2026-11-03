// lib/features/hr/widgets/pending_accounts_tile.dart
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/hr/data/accounts_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// HR dashboard card: sign-ups waiting for HR, opens the New accounts screen.
class PendingAccountsTile extends StatefulWidget {
  const PendingAccountsTile({super.key});

  @override
  State<PendingAccountsTile> createState() => _PendingAccountsTileState();
}

class _PendingAccountsTileState extends State<PendingAccountsTile> {
  final _repo = AccountsRepository();
  int? _count;

  @override
  void initState() {
    super.initState();
    _loadCount();
  }

  Future<void> _loadCount() async {
    try {
      final n = await _repo.countPending();
      if (mounted) setState(() => _count = n);
    } catch (e) {
      debugPrint('PENDING ACCOUNTS COUNT ERROR: ${e.runtimeType} -> $e');
      // The count is cosmetic: the tile still opens the list.
    }
  }

  Future<void> _open() async {
    await context.push(AppConstants.hrAccounts);
    if (mounted) _loadCount(); // approvals and rejections change the count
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
              const Icon(Icons.how_to_reg, color: Appcolors.orange),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(LocaleKeys.accounts_title),
                      style: AppText.bodyBold,
                    ),
                    Text(
                      count == null
                          ? context.tr(LocaleKeys.accounts_tile_hint)
                          : count == 0
                          ? context.tr(LocaleKeys.accounts_tile_none)
                          : context.tr(
                              LocaleKeys.accounts_tile_waiting,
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
