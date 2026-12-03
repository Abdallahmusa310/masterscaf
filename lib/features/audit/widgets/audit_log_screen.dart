import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/app_page.dart';
import 'package:masterscaf/core/widgets/page_states.dart';
import 'package:masterscaf/features/audit/data/audit_entry.dart';
import 'package:masterscaf/features/audit/data/audit_repository.dart';
import 'package:masterscaf/features/audit/widgets/log/audit_details_sheet.dart';
import 'package:masterscaf/features/audit/widgets/log/audit_entry_tile.dart';
import 'package:masterscaf/features/audit/widgets/log/audit_filters.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// HR: who changed what and when (read-only). This screen loads the entries;
/// the filters, the row and the details sheet are widgets in `log/`.
class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key});

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  final _repo = AuditRepository();

  AuditEntityFilter _entity = AuditEntityFilter.all;
  AuditPeriod _period = AuditPeriod.week;

  List<AuditEntry> _entries = [];
  bool _truncated = false;
  bool _loading = true;
  String? _error;

  // Only the newest load may update the screen (a slow old answer is ignored).
  int _loadSeq = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// [silent] keeps the list on screen (no spinner): used for pull-to-refresh.
  /// A silent failure shows a snackbar instead of replacing the list with an
  /// error.
  Future<void> _load({bool silent = false}) async {
    final seq = ++_loadSeq;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final result = await _repo.fetch(
        entity: _entity.entity,
        since: _period.since,
      );
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _entries = result.entries;
        _truncated = result.truncated;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('AUDIT ERROR: ${e.runtimeType} -> $e');
      if (!mounted || seq != _loadSeq) return;
      final message = mapError(e);
      setState(() {
        _loading = false;
        if (!silent) _error = message;
      });
      if (silent) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      showBack: true,
      onRefresh: () => _load(silent: true),
      children: [
        Text(context.tr(LocaleKeys.audit_log_title), style: AppText.h1),
        SizedBox(height: 4.h),
        Text(
          context.tr(LocaleKeys.audit_log_description),
          style: AppText.secondary,
        ),
        SizedBox(height: 12.h),
        AuditFilters(
          period: _period,
          entity: _entity,
          onPeriod: (p) {
            setState(() => _period = p);
            _load();
          },
          onEntity: (e) {
            setState(() => _entity = e);
            _load();
          },
        ),
        SizedBox(height: 12.h),
        ..._list(),
      ],
    );
  }

  List<Widget> _list() {
    if (_loading) return const [PageLoading()];
    if (_error != null) {
      return [PageError(message: _error!, onRetry: _load)];
    }

    if (_entries.isEmpty) {
      return [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 32.h),
          child: Center(
            child: Text(
              context.tr(LocaleKeys.audit_log_empty),
              style: AppText.secondary,
            ),
          ),
        ),
      ];
    }

    return [
      if (_truncated) ...[
        ErrorBanner(
          message: context.tr(
            LocaleKeys.audit_log_truncated,
            namedArgs: {'limit': '${AuditRepository.limit}'},
          ),
        ),
        SizedBox(height: 8.h),
      ],
      for (final e in _entries) ...[
        AuditEntryTile(entry: e, onTap: () => showAuditDetails(context, e)),
        SizedBox(height: 8.h),
      ],
    ];
  }
}
