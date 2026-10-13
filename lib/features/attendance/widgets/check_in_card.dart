import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/Sharedboutton.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/features/attendance/data/attendance_repository.dart';
import 'package:masterscaf/features/attendance/data/location_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Today's attendance + the main Check in / Check out action.
/// Reusable: the same card is used by Employee, Manager and HR screens.
class CheckInCard extends StatefulWidget {
  const CheckInCard({super.key});

  @override
  State<CheckInCard> createState() => _CheckInCardState();
}

class _CheckInCardState extends State<CheckInCard> {
  final _repo = AttendanceRepository();
  final _location = LocationService();

  bool _loadingToday = true;
  String? _loadError;
  AttendanceRecord? _today;

  bool _busy = false;
  String _busyText = '';
  String? _actionError;
  LocationFailure? _locationFailure;

  @override
  void initState() {
    super.initState();
    _loadToday();
  }

  Future<void> _loadToday() async {
    setState(() {
      _loadingToday = true;
      _loadError = null;
    });
    try {
      final record = await _repo.fetchToday();
      if (!mounted) return;
      setState(() => _today = record);
    } catch (e) {
      debugPrint('LOAD TODAY ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _loadError = mapError(e));
    } finally {
      if (mounted) setState(() => _loadingToday = false);
    }
  }

  Future<void> _perform({required bool checkIn}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyText = 'Getting your location…';
      _actionError = null;
      _locationFailure = null;
    });

    try {
      final pos = await _location.getCurrent();
      if (!mounted) return;
      setState(() => _busyText = 'Saving…');

      final record = checkIn
          ? await _repo.checkIn(pos.lat, pos.lng)
          : await _repo.checkOut(pos.lat, pos.lng);
      if (!mounted) return;
      setState(() => _today = record);

      final time = formatTime(checkIn ? record.checkIn : record.checkOut!);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            checkIn ? 'Checked in at $time' : 'Checked out at $time',
          ),
        ),
      );
    } on LocationException catch (e) {
      if (!mounted) return;
      setState(() => _locationFailure = e.failure);
    } catch (e) {
      debugPrint('ATTENDANCE ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _actionError = mapError(e));

      // The screen was out of sync (e.g. another phone already checked in): reload.
      if (e is PostgrestException &&
          (e.message.contains('ALREADY_') ||
              e.message.contains('NO_CHECK_IN'))) {
        await _loadToday();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  StatusInfo _cardStatus(AttendanceRecord? r) {
    if (r == null) {
      return const StatusInfo(
        'No record yet',
        Appcolors.neutralBg,
        Appcolors.textSecondary,
      );
    }
    if (r.isCompleted) {
      return const StatusInfo(
        'Completed',
        Appcolors.successBg,
        Appcolors.successFg,
      );
    }
    if (r.status == 'late') {
      return const StatusInfo('Late', Appcolors.warningBg, Appcolors.warningFg);
    }
    return const StatusInfo(
      'Checked in',
      Appcolors.successBg,
      Appcolors.successFg,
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
            onPressed: _loadToday,
            child: Text('Retry', style: AppText.link),
          ),
        ],
      );
    }

    final today = _today;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("Today's Attendance", style: AppText.secondary),
            StatusBadge(info: _cardStatus(today)),
          ],
        ),
        SizedBox(height: 12.h),
        if (today == null)
          Text('Not Checked In', style: AppText.h1)
        else
          Row(
            children: [
              _time('Check-in', formatTime(today.checkIn)),
              _time(
                'Check-out',
                today.checkOut == null ? '—' : formatTime(today.checkOut!),
              ),
            ],
          ),
        SizedBox(height: 16.h),
        if (today == null)
          Sharedboutton(
            text: 'CHECK IN',
            color: Appcolors.orange,
            width: double.infinity,
            height: 64.h,
            isLoading: _busy,
            onTap: () => _perform(checkIn: true),
          )
        else if (!today.isCompleted)
          Sharedboutton(
            text: 'CHECK OUT',
            color: Appcolors.black,
            width: double.infinity,
            height: 64.h,
            isLoading: _busy,
            onTap: () => _perform(checkIn: false),
          )
        else
          Center(
            child: Text(
              'Total ${formatDuration(today.worked!)}',
              style: AppText.title,
            ),
          ),
        if (_busy) ...[
          SizedBox(height: 10.h),
          Text(_busyText, textAlign: TextAlign.center, style: AppText.caption),
        ],
        if (_locationFailure != null) ...[
          SizedBox(height: 12.h),
          _locationProblem(_locationFailure!, today == null),
        ],
        if (_actionError != null) ...[
          SizedBox(height: 12.h),
          ErrorBanner(message: _actionError!),
        ],
      ],
    );
  }

  Widget _time(String label, String value) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.caption),
        Text(value, style: AppText.h2),
      ],
    ),
  );

  Widget _locationProblem(LocationFailure failure, bool isCheckIn) {
    final (message, needsSettings) = switch (failure) {
      LocationFailure.serviceDisabled => (
        'Location is turned off. Turn on GPS and try again.',
        true,
      ),
      LocationFailure.permissionDenied => (
        'Location permission is required to record attendance.',
        false,
      ),
      LocationFailure.permissionDeniedForever => (
        'Location permission is blocked. Enable it from the app settings.',
        true,
      ),
      LocationFailure.unavailable => (
        'Could not get your location. Try again near a window or outdoors.',
        false,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ErrorBanner(message: message),
        Wrap(
          alignment: WrapAlignment.end,
          children: [
            if (needsSettings)
              TextButton(
                onPressed: () => _location.openSettingsFor(failure),
                child: Text('Open settings', style: AppText.link),
              ),
            TextButton(
              onPressed: () => _perform(checkIn: isCheckIn),
              child: Text('Try again', style: AppText.link),
            ),
          ],
        ),
      ],
    );
  }
}
