import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/features/hr/data/accounts_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

class NewAccountsScreen extends StatefulWidget {
  const NewAccountsScreen({super.key});

  @override
  State<NewAccountsScreen> createState() => _NewAccountsScreenState();
}

class _NewAccountsScreenState extends State<NewAccountsScreen> {
  final _repo = AccountsRepository();

  List<PendingAccount> _accounts = [];
  bool _loading = true;
  String? _error;
  String? _busyId;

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
      final list = await _repo.fetchPending();
      if (!mounted) return;
      setState(() => _accounts = list);
    } catch (e) {
      debugPrint('ACCOUNTS ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _decide(PendingAccount a, String status) async {
    if (status == 'rejected') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            ctx.tr(LocaleKeys.accounts_reject_title),
            style: AppText.title,
          ),
          content: Text(
            ctx.tr(
              LocaleKeys.accounts_reject_message,
              namedArgs: {'name': a.name},
            ),
            style: AppText.body,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                ctx.tr(LocaleKeys.common_cancel),
                style: AppText.link,
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                ctx.tr(LocaleKeys.accounts_reject),
                style: AppText.link.copyWith(color: Appcolors.error),
              ),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() => _busyId = a.id);
    try {
      await _repo.setStatus(a.id, status);
      if (!mounted) return;
      setState(() => _accounts = _accounts.where((x) => x.id != a.id).toList());
    } catch (e) {
      debugPrint('ACCOUNT UPDATE ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mapError(e))));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: RefreshIndicator(
        color: Appcolors.orange,
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [const SharedSliverAppBar(showBack: true), ..._body()],
        ),
      ),
    );
  }

  List<Widget> _body() {
    if (_loading) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: CircularProgressIndicator(color: Appcolors.orange),
          ),
        ),
      ];
    }
    if (_error != null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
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
            ),
          ),
        ),
      ];
    }
    if (_accounts.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Text(
              context.tr(LocaleKeys.accounts_empty),
              style: AppText.secondary,
            ),
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: EdgeInsets.all(16.w),
        sliver: SliverList.separated(
          itemCount: _accounts.length,
          separatorBuilder: (_, _) => SizedBox(height: 12.h),
          itemBuilder: (_, i) => _card(_accounts[i]),
        ),
      ),
    ];
  }

  Widget _card(PendingAccount a) {
    final busy = _busyId == a.id;
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Appcolors.white,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(a.name, style: AppText.title),
          SizedBox(height: 2.h),
          Text(a.email, style: AppText.secondary),
          Text(
            context.tr(
              LocaleKeys.accounts_department,
              namedArgs: {'name': a.departmentName ?? '-'},
            ),
            style: AppText.secondary,
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: Sharedboutton(
                  text: context.tr(LocaleKeys.accounts_activate),
                  color: Appcolors.orange,
                  width: double.infinity,
                  height: 44.h,
                  fontsize: 14.sp,
                  isLoading: busy,
                  onTap: busy ? null : () => _decide(a, 'active'),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Sharedboutton(
                  text: context.tr(LocaleKeys.accounts_reject),
                  color: Appcolors.white,
                  bordercolor: Appcolors.border,
                  colortext: Appcolors.error,
                  width: double.infinity,
                  height: 44.h,
                  fontsize: 14.sp,
                  onTap: busy ? null : () => _decide(a, 'rejected'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
