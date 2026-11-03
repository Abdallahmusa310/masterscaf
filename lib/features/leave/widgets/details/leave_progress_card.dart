import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/leave/data/leave_models.dart';
import 'package:masterscaf/features/leave/widgets/details/leave_card.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// done = approved by a person, rejected = rejected by a person,
/// auto = the database job passed the manager step (nobody decided),
/// waiting = it is this stage's turn, idle = not reached yet.
enum _StepState { done, rejected, auto, waiting, idle }

class _Step {
  const _Step(this.title, this.subtitle, this.state);

  final String title;
  final String subtitle;
  final _StepState state;
}

/// "21 Oct, 03:10 PM": month names follow the app language, digits are 0-9.
/// Created on every call so it always uses the current language.
String _stamp(DateTime d) =>
    westernDigits(DateFormat('d MMM, hh:mm a').format(d));

/// Submitted -> Department manager (only when the request needs one) -> HR.
class LeaveProgressCard extends StatelessWidget {
  const LeaveProgressCard({super.key, required this.request});

  final LeaveRequest request;

  @override
  Widget build(BuildContext context) {
    return LeaveCard(
      children: [
        Text(context.tr(LocaleKeys.leave_progress), style: AppText.title),
        SizedBox(height: 8.h),
        for (final s in _steps(context, request)) _StepRow(step: s),
      ],
    );
  }
}

/// Each stage is read from the approvals, so old requests that HR reviewed
/// first are still shown correctly. A manager step written by the database
/// job (is_auto) is shown as "Passed to HR automatically", never as an
/// approval.
List<_Step> _steps(BuildContext context, LeaveRequest r) {
  final hr = r.approvalFor('hr');
  final mgr = r.approvalFor('manager');
  final cancelled = r.status == 'cancelled';
  final rejected = r.status == 'rejected';

  String decided(LeaveApproval a) {
    final label = a.decision == 'approved'
        ? context.tr(LocaleKeys.leave_approved)
        : context.tr(LocaleKeys.leave_rejected);
    return '$label · ${_stamp(a.decidedAt)}';
  }

  _Step stage(
    String title,
    LeaveApproval? approval, {
    required bool myTurn,
    required String waitingText,
    required String idleText,
  }) {
    if (approval != null) {
      if (approval.isAuto) {
        return _Step(
          title,
          '${context.tr(LocaleKeys.leave_passed_auto)} · ${_stamp(approval.decidedAt)}',
          _StepState.auto,
        );
      }
      return _Step(
        title,
        decided(approval),
        approval.decision == 'approved' ? _StepState.done : _StepState.rejected,
      );
    }
    if (cancelled) {
      return _Step(
        title,
        context.tr(LocaleKeys.leave_cancelled_before),
        _StepState.idle,
      );
    }
    if (rejected) {
      return _Step(
        title,
        context.tr(LocaleKeys.leave_not_reached),
        _StepState.idle,
      );
    }
    if (myTurn) return _Step(title, waitingText, _StepState.waiting);
    return _Step(title, idleText, _StepState.idle);
  }

  return [
    _Step(
      context.tr(LocaleKeys.leave_step_submitted),
      _stamp(r.createdAt),
      _StepState.done,
    ),
    if (r.needsManager)
      stage(
        context.tr(LocaleKeys.leave_step_manager),
        mgr,
        myTurn: r.status == 'pending_manager',
        waitingText: context.tr(LocaleKeys.leave_waiting_manager),
        idleText: context.tr(LocaleKeys.leave_before_hr),
      ),
    stage(
      context.tr(LocaleKeys.leave_step_hr),
      hr,
      myTurn: r.status == 'pending_hr',
      waitingText: context.tr(LocaleKeys.leave_waiting_hr),
      idleText: context.tr(LocaleKeys.leave_after_manager),
    ),
  ];
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step});

  final _Step step;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (step.state) {
      _StepState.done => (Icons.check_circle, Appcolors.successFg),
      _StepState.rejected => (Icons.cancel, Appcolors.errorFg),
      _StepState.auto => (Icons.fast_forward, Appcolors.warningFg),
      _StepState.waiting => (Icons.hourglass_top, Appcolors.warningFg),
      _StepState.idle => (Icons.radio_button_unchecked, Appcolors.hint),
    };
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22.sp),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.title, style: AppText.bodyBold),
                Text(step.subtitle, style: AppText.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
