import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/widgets/confirm_dialog.dart';
import 'package:masterscaf/core/widgets/info_card.dart';
import 'package:masterscaf/core/widgets/page_states.dart';
import 'package:masterscaf/features/rating/data/rating_repository.dart';
import 'package:masterscaf/features/rating/widgets/section/rating_actions.dart';
import 'package:masterscaf/features/rating/widgets/section/rating_current_row.dart';
import 'package:masterscaf/features/rating/widgets/section/rating_picker.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Inside the employee details page.
/// The department manager can rate (1..10), renew and remove. HR and others
/// only read. The decision comes from the database (can_rate_employee), not
/// from the role in the app. This widget loads and runs the actions; the
/// pieces are in `section/`.
class EmployeeRatingSection extends StatefulWidget {
  const EmployeeRatingSection({super.key, required this.employeeId});

  final String employeeId;

  @override
  State<EmployeeRatingSection> createState() => _EmployeeRatingSectionState();
}

class _EmployeeRatingSectionState extends State<EmployeeRatingSection> {
  final _repo = RatingRepository();

  EmployeeRating? _current;
  bool _canRate = false;
  int? _selected;

  bool _loading = true;
  bool _saving = false;
  bool _removing = false;
  String? _error;
  String? _actionError;

  // Only the newest load may update the widget (a slow old answer is ignored).
  int _loadSeq = 0;

  bool get _busy => _saving || _removing;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// [quiet] re-reads after an action without a spinner. If a quiet read
  /// fails, the data already on screen stays (the action itself succeeded).
  Future<void> _load({bool quiet = false}) async {
    final seq = ++_loadSeq;
    if (!quiet) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final r = await Future.wait<Object?>([
        _repo.fetchOf(widget.employeeId),
        _repo.canRate(widget.employeeId),
      ]);
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _current = r[0] as EmployeeRating?;
        _canRate = r[1] as bool;
        _selected = _current?.rating;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('RATING LOAD ERROR: ${e.runtimeType} -> $e');
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _loading = false;
        if (!quiet) _error = mapError(e);
      });
    }
  }

  /// Runs save / remove, re-reads the rating, and shows the result.
  Future<void> _run(
    Future<void> Function() action,
    String doneKey, {
    required bool removing,
  }) async {
    setState(() {
      if (removing) {
        _removing = true;
      } else {
        _saving = true;
      }
      _actionError = null;
    });
    try {
      await action();
      await _load(quiet: true);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr(doneKey))));
    } catch (e) {
      debugPrint('RATING ACTION ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _actionError = mapError(e));
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _removing = false;
        });
      }
    }
  }

  Future<void> _save() async {
    final value = _selected;
    if (value == null || _busy) return;
    await _run(
      () => _repo.rate(widget.employeeId, value),
      LocaleKeys.rating_saved,
      removing: false,
    );
  }

  Future<void> _remove() async {
    if (_busy) return;
    final ok = await showConfirmDialog(
      context,
      title: context.tr(LocaleKeys.rating_remove_title),
      message: context.tr(LocaleKeys.rating_remove_message),
      confirmText: context.tr(LocaleKeys.rating_remove_confirm),
      destructive: true,
    );
    if (!ok || !mounted) return;
    await _run(
      () => _repo.delete(widget.employeeId),
      LocaleKeys.rating_removed,
      removing: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 16.h),
        child: const Center(
          child: CircularProgressIndicator(color: Appcolors.orange),
        ),
      );
    }
    if (_error != null) {
      return PageError(message: _error!, onRetry: _load);
    }

    final current = _current;
    final canSave = _selected != null && _selected != current?.rating && !_busy;

    return InfoCard(
      children: [
        RatingCurrentRow(current: current),
        if (_canRate) ...[
          SizedBox(height: 16.h),
          RatingPicker(
            selected: _selected,
            enabled: !_busy,
            onSelected: (v) => setState(() => _selected = v),
          ),
          SizedBox(height: 16.h),
          RatingActions(
            canSave: canSave,
            hasCurrent: current != null,
            saving: _saving,
            removing: _removing,
            busy: _busy,
            onSave: _save,
            onRemove: _remove,
          ),
          if (_actionError != null) ...[
            SizedBox(height: 12.h),
            ErrorBanner(message: _actionError!),
          ],
        ],
      ],
    );
  }
}
