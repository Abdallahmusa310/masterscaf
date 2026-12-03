import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/features/attendance/data/attendance_repository.dart';
import 'package:masterscaf/features/attendance/data/location_service.dart';
import 'package:masterscaf/features/attendance/widgets/check_in_action.dart';
import 'package:masterscaf/features/attendance/widgets/location_problem.dart';
import 'package:masterscaf/features/attendance/widgets/today_summary.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Today's attendance + the main Check in / Check out action.
/// Reusable: the same card is used by Employee, Manager and HR screens.
class CheckInCard extends StatefulWidget {
  const CheckInCard({super.key});

  @override
  State<CheckInCard> createState() => _CheckInCardState();
}

class _CheckInCardState extends State<CheckInCard> with WidgetsBindingObserver {
  final _repo = AttendanceRepository();
  final _location = LocationService();

  bool _loadingToday = true;
  String? _loadError;
  AttendanceRecord? _today;

  bool _busy = false;
  String _busyText = '';
  String? _actionError;
  LocationFailure? _locationFailure;

  // Only the newest load may update the screen (a slow old answer is ignored).
  int _loadSeq = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back to the app (maybe the next day): re-read today quietly.
    if (state == AppLifecycleState.resumed && !_busy && !_loadingToday) {
      _load(silent: true);
    }
  }

  /// Loads today's record. [silent] keeps the card as it is (no spinner and
  /// no error). Returns true only if this load's result was applied.
  Future<bool> _load({bool silent = false}) async {
    final seq = ++_loadSeq;
    if (!silent) {
      setState(() {
        _loadingToday = true;
        _loadError = null;
      });
    }
    try {
      final record = await _repo.fetchToday();
      if (!mounted || seq != _loadSeq) return false;
      setState(() {
        _today = record;
        _loadingToday = false;
        _loadError = null;
      });
      return true;
    } catch (e) {
      if (!mounted || seq != _loadSeq) return false;
      setState(() {
        _loadingToday = false;
        if (!silent) _loadError = mapError(e);
      });
      return false;
    }
  }

  Future<void> _perform({required bool checkIn}) async {
    if (_busy) return; // blocks a second tap while one is running

    setState(() {
      _busy = true;
      _busyText = LocaleKeys.attendance_check_in_getting_location.tr();
      _actionError = null;
      _locationFailure = null;
    });

    try {
      final pos = await _location.getCurrent();
      if (!mounted) return;
      setState(() => _busyText = LocaleKeys.attendance_check_in_saving.tr());

      final record = checkIn
          ? await _repo.checkIn(pos.lat, pos.lng, mocked: pos.mocked)
          : await _repo.checkOut(pos.lat, pos.lng, mocked: pos.mocked);
      if (!mounted) return;

      _loadSeq++; // drop any older load still in flight
      setState(() => _today = record);
      _snack(checkIn, record);
    } on LocationException catch (e) {
      if (!mounted) return;
      setState(() => _locationFailure = e.failure);
    } catch (e) {
      if (!mounted) return;
      setState(() => _actionError = mapError(e));

      // The request may have reached the server even though the answer never
      // came back, or another phone already did it: re-read the truth.
      final synced = await _load(silent: true);
      if (!mounted || !synced) return;

      // If the server already has what the user wanted, it is not an error.
      final done = checkIn ? _today != null : (_today?.isCompleted ?? false);
      if (done) setState(() => _actionError = null);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(bool checkIn, AttendanceRecord r) {
    final key = checkIn
        ? LocaleKeys.attendance_check_in_checked_in_at
        : LocaleKeys.attendance_check_in_checked_out_at;
    final time = formatTime(checkIn ? r.checkIn : (r.checkOut ?? r.checkIn));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(key.tr(namedArgs: {'time': time}))),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Appcolors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: _content(),
    );
  }

  Widget _content() {
    if (_loadingToday) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 24.h),
        child: const Center(
          child: CircularProgressIndicator(color: Appcolors.orange),
        ),
      );
    }

    if (_loadError != null) {
      return Column(
        children: [
          ErrorBanner(message: _loadError!),
          TextButton(
            onPressed: _load,
            child: Text(LocaleKeys.common_retry.tr(), style: AppText.link),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TodaySummary(today: _today),
        SizedBox(height: 16.h),
        CheckInAction(
          today: _today,
          busy: _busy,
          onCheckIn: () => _perform(checkIn: true),
          onCheckOut: () => _perform(checkIn: false),
        ),
        if (_busy) ...[
          SizedBox(height: 10.h),
          Text(_busyText, textAlign: TextAlign.center, style: AppText.caption),
        ],
        if (_locationFailure != null) ...[
          SizedBox(height: 12.h),
          LocationProblem(
            failure: _locationFailure!,
            onRetry: () => _perform(checkIn: _today == null),
            onOpenSettings: () => _location.openSettingsFor(_locationFailure!),
          ),
        ],
        if (_actionError != null) ...[
          SizedBox(height: 12.h),
          ErrorBanner(message: _actionError!),
        ],
      ],
    );
  }
}
