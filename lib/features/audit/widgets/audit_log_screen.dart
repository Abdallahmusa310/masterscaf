import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/app_page.dart';
import 'package:masterscaf/features/audit/data/audit_entry.dart';
import 'package:masterscaf/features/audit/data/audit_repository.dart';

/// HR: who changed what and when (read-only).
class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key});

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  static const _entityFilters = <(String, String)>[
    ('all', 'all'),
    ('attendance', 'attendance'),
    ('profiles', 'accounts'),
    ('settings', 'settings'),
    ('holidays', 'holidays'),
    ('departments', 'departments'),
  ];

  static const _periodFilters = <(String, String)>[
    ('today', 'today'),
    ('week', 'seven_days'),
    ('month', 'thirty_days'),
    ('all', 'all_time'),
  ];

  final _repo = AuditRepository();

  String _entity = 'all';
  String _period = 'week';

  List<AuditEntry> _entries = [];
  bool _truncated = false;
  bool _loading = true;
  String? _error;

  String get _locale => context.locale.toString();

  String _formatStamp(DateTime date) =>
      DateFormat('d MMM, hh:mm a', _locale).format(date);

  String _entityLabel(String key) {
    return switch (key) {
      'all' => LocaleKeys.audit_log_filter_all.tr(),
      'attendance' => LocaleKeys.audit_log_filter_attendance.tr(),
      'accounts' => LocaleKeys.audit_log_filter_accounts.tr(),
      'settings' => LocaleKeys.audit_log_filter_settings.tr(),
      'holidays' => LocaleKeys.audit_log_filter_holidays.tr(),
      'departments' => LocaleKeys.audit_log_filter_departments.tr(),
      _ => key,
    };
  }

  String _periodLabel(String key) {
    return switch (key) {
      'today' => LocaleKeys.audit_log_period_today.tr(),
      'seven_days' => LocaleKeys.audit_log_period_seven_days.tr(),
      'thirty_days' => LocaleKeys.audit_log_period_thirty_days.tr(),
      'all_time' => LocaleKeys.audit_log_period_all_time.tr(),
      _ => key,
    };
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  DateTime? get _since {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return switch (_period) {
      'today' => today,
      'week' => today.subtract(const Duration(days: 6)),
      'month' => today.subtract(const Duration(days: 29)),
      _ => null,
    };
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final result = await _repo.fetch(
        entity: _entity == 'all' ? null : _entity,
        since: _since,
      );

      if (!mounted) return;

      setState(() {
        _entries = result.entries;
        _truncated = result.truncated;
        _error = null;
      });
    } catch (e) {
      debugPrint('AUDIT ERROR: ${e.runtimeType} -> $e');

      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _setEntity(String value) {
    setState(() => _entity = value);
    _load();
  }

  void _setPeriod(String value) {
    setState(() => _period = value);
    _load();
  }

  IconData _icon(String entity) => switch (entity) {
    'attendance' => Icons.edit_calendar_outlined,
    'settings' => Icons.settings_outlined,
    'profiles' => Icons.manage_accounts_outlined,
    'holidays' => Icons.event_outlined,
    'departments' => Icons.apartment_outlined,
    _ => Icons.history,
  };

  void _showDetails(AuditEntry e) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Appcolors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(e.title, style: AppText.title),
              SizedBox(height: 4.h),
              Text(
                '${e.actorName} · ${_formatStamp(e.createdAt)}',
                style: AppText.caption,
              ),
              if (e.reason != null && e.reason!.isNotEmpty) ...[
                SizedBox(height: 12.h),
                Text(LocaleKeys.audit_log_reason.tr(), style: AppText.caption),
                Text(e.reason!, style: AppText.body),
              ],
              if (e.changes.isNotEmpty) ...[
                SizedBox(height: 16.h),
                Text(
                  LocaleKeys.audit_log_what_changed.tr(),
                  style: AppText.bodyBold,
                ),
                SizedBox(height: 8.h),
                for (final c in e.changes) ...[
                  Text(c.label, style: AppText.caption),
                  Text('${c.from}  →  ${c.to}', style: AppText.body),
                  SizedBox(height: 8.h),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      showBack: true,
      onRefresh: () => _load(silent: true),
      children: _content(),
    );
  }

  List<Widget> _content() {
    return [
      Text(LocaleKeys.audit_log_title.tr(), style: AppText.h1),
      SizedBox(height: 4.h),
      Text(LocaleKeys.audit_log_description.tr(), style: AppText.secondary),
      SizedBox(height: 12.h),
      Wrap(
        spacing: 8.w,
        children: [
          for (final f in _periodFilters)
            _chip(_periodLabel(f.$2), _period == f.$1, () => _setPeriod(f.$1)),
        ],
      ),
      SizedBox(height: 4.h),
      Wrap(
        spacing: 8.w,
        children: [
          for (final f in _entityFilters)
            _chip(_entityLabel(f.$2), _entity == f.$1, () => _setEntity(f.$1)),
        ],
      ),
      SizedBox(height: 12.h),
      ..._list(),
    ];
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
    label: Text(label, style: AppText.badge),
    selected: selected,
    showCheckmark: false,
    backgroundColor: Appcolors.white,
    selectedColor: Appcolors.orange.withValues(alpha: 0.25),
    side: const BorderSide(color: Appcolors.border),
    onSelected: (_) => onTap(),
  );

  List<Widget> _list() {
    if (_loading) {
      return [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48.h),
          child: const Center(
            child: CircularProgressIndicator(color: Appcolors.orange),
          ),
        ),
      ];
    }

    if (_error != null) {
      return [
        ErrorBanner(message: _error!),
        TextButton(
          onPressed: _load,
          child: Text(LocaleKeys.common_retry.tr(), style: AppText.link),
        ),
      ];
    }

    if (_entries.isEmpty) {
      return [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 32.h),
          child: Center(
            child: Text(
              LocaleKeys.audit_log_empty.tr(),
              style: AppText.secondary,
            ),
          ),
        ),
      ];
    }

    return [
      if (_truncated) ...[
        ErrorBanner(
          message: LocaleKeys.audit_log_truncated.tr(
            namedArgs: {'limit': '${AuditRepository.limit}'},
          ),
        ),
        SizedBox(height: 8.h),
      ],
      for (final e in _entries) ...[_item(e), SizedBox(height: 8.h)],
    ];
  }

  Widget _item(AuditEntry e) {
    final radius = BorderRadius.circular(14.r);

    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => _showDetails(e),
        child: Padding(
          padding: EdgeInsets.all(14.w),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18.r,
                backgroundColor: Appcolors.black,
                child: Icon(
                  _icon(e.entity),
                  size: 18.sp,
                  color: Appcolors.orange,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.title, style: AppText.bodyBold),
                    SizedBox(height: 2.h),
                    Text(
                      '${e.actorName} · ${_formatStamp(e.createdAt)}',
                      style: AppText.caption,
                    ),
                    if (e.reason != null && e.reason!.isNotEmpty) ...[
                      SizedBox(height: 2.h),
                      Text(
                        '${LocaleKeys.audit_log_reason.tr()}: ${e.reason}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption,
                      ),
                    ],
                  ],
                ),
              ),
              if (e.changes.isNotEmpty || (e.reason ?? '').isNotEmpty)
                const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
