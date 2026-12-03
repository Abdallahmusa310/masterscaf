import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/widgets/app_choice_chip.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// How far back to read. [since] is the start of the period (null = no limit).
enum AuditPeriod {
  today,
  week,
  month,
  all;

  DateTime? get since {
    final n = DateTime.now();
    return switch (this) {
      AuditPeriod.today => DateTime(n.year, n.month, n.day),
      AuditPeriod.week => DateTime(n.year, n.month, n.day - 6),
      AuditPeriod.month => DateTime(n.year, n.month, n.day - 29),
      AuditPeriod.all => null,
    };
  }
}

/// Which kind of record to read. [entity] is the database name
/// (null = everything).
enum AuditEntityFilter {
  all(null),
  attendance('attendance'),
  accounts('profiles'),
  settings('settings'),
  holidays('holidays'),
  departments('departments');

  const AuditEntityFilter(this.entity);

  final String? entity;
}

/// Period chips and record-type chips.
class AuditFilters extends StatelessWidget {
  const AuditFilters({
    super.key,
    required this.period,
    required this.entity,
    required this.onPeriod,
    required this.onEntity,
  });

  final AuditPeriod period;
  final AuditEntityFilter entity;
  final ValueChanged<AuditPeriod> onPeriod;
  final ValueChanged<AuditEntityFilter> onEntity;

  String _periodLabel(BuildContext c, AuditPeriod p) => switch (p) {
    AuditPeriod.today => c.tr(LocaleKeys.audit_log_period_today),
    AuditPeriod.week => c.tr(LocaleKeys.audit_log_period_seven_days),
    AuditPeriod.month => c.tr(LocaleKeys.audit_log_period_thirty_days),
    AuditPeriod.all => c.tr(LocaleKeys.audit_log_period_all_time),
  };

  String _entityLabel(BuildContext c, AuditEntityFilter e) => switch (e) {
    AuditEntityFilter.all => c.tr(LocaleKeys.audit_log_filter_all),
    AuditEntityFilter.attendance => c.tr(
      LocaleKeys.audit_log_filter_attendance,
    ),
    AuditEntityFilter.accounts => c.tr(LocaleKeys.audit_log_filter_accounts),
    AuditEntityFilter.settings => c.tr(LocaleKeys.audit_log_filter_settings),
    AuditEntityFilter.holidays => c.tr(LocaleKeys.audit_log_filter_holidays),
    AuditEntityFilter.departments => c.tr(
      LocaleKeys.audit_log_filter_departments,
    ),
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8.w,
          children: [
            for (final p in AuditPeriod.values)
              AppChoiceChip(
                label: _periodLabel(context, p),
                selected: period == p,
                onSelected: () => onPeriod(p),
              ),
          ],
        ),
        SizedBox(height: 4.h),
        Wrap(
          spacing: 8.w,
          children: [
            for (final e in AuditEntityFilter.values)
              AppChoiceChip(
                label: _entityLabel(context, e),
                selected: entity == e,
                onSelected: () => onEntity(e),
              ),
          ],
        ),
      ],
    );
  }
}
