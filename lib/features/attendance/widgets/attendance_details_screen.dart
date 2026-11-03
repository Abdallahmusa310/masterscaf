import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/page_states.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/features/attendance/data/attendance_repository.dart';
import 'package:masterscaf/features/attendance/widgets/details/attendance_cards.dart';
import 'package:masterscaf/features/attendance/widgets/details/attendance_header.dart';
import 'package:masterscaf/features/attendance/widgets/details/edit_attendance_sheet.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// One attendance record. [canEdit] (HR only) shows the "Edit attendance"
/// action. This screen loads the record; the rest is in the `details/` widgets.
class AttendanceDetailsScreen extends StatefulWidget {
  const AttendanceDetailsScreen({
    super.key,
    required this.id,
    this.canEdit = false,
  });

  final String id;
  final bool canEdit;

  @override
  State<AttendanceDetailsScreen> createState() =>
      _AttendanceDetailsScreenState();
}

class _AttendanceDetailsScreenState extends State<AttendanceDetailsScreen> {
  final _repo = AttendanceRepository();

  AttendanceRecord? _record;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// [silent] re-reads the record without a spinner or an error screen
  /// (used after an edit, when the old data is still on the screen).
  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final r = await _repo.fetchById(widget.id);
      if (!mounted) return;
      setState(() => _record = r);
    } catch (e) {
      debugPrint('DETAILS ERROR: ${e.runtimeType} -> $e');
      if (mounted && !silent) setState(() => _error = mapError(e));
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  Future<void> _edit() async {
    final saved = await showEditAttendanceSheet(
      context,
      record: _record!,
      repo: _repo,
    );
    if (!saved || !mounted) return;
    await _load(silent: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(LocaleKeys.attendance_details_updated.tr())),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: CustomScrollView(
        slivers: [
          const SharedSliverAppBar(showBack: true),
          SliverToBoxAdapter(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading && _record == null) return const PageLoading();
    if (_error != null && _record == null) {
      return Padding(
        padding: EdgeInsets.all(16.w),
        child: PageError(message: _error!, onRetry: _load),
      );
    }

    final r = _record!;
    return Padding(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AttendanceHeader(record: r),
          SizedBox(height: 16.h),
          AttendanceTimesCard(record: r),
          SizedBox(height: 12.h),
          AttendanceLocationsCard(record: r),
          SizedBox(height: 12.h),
          AttendanceMetaCard(record: r),
          if (widget.canEdit) ...[
            SizedBox(height: 16.h),
            Sharedboutton(
              text: LocaleKeys.attendance_edit_title.tr(),
              color: Appcolors.white,
              bordercolor: Appcolors.border,
              colortext: Appcolors.black,
              width: double.infinity,
              height: 48.h,
              fontsize: 15.sp,
              onTap: _edit,
            ),
          ],
          SizedBox(height: 24.h),
        ],
      ),
    );
  }
}
