import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Asks for the rejection note (required).
/// Returns the note, or null if the sheet was dismissed.
Future<String?> showRejectSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Appcolors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
    ),
    builder: (_) => const _RejectSheet(),
  );
}

class _RejectSheet extends StatefulWidget {
  const _RejectSheet();

  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<_RejectSheet> {
  final _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final note = _note.text.trim();
    if (note.isEmpty) {
      setState(() => _error = context.tr(LocaleKeys.leave_note_required));
      return;
    }
    Navigator.pop(context, note);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr(LocaleKeys.leave_reject_title),
              style: AppText.title,
            ),
            SizedBox(height: 4.h),
            Text(
              context.tr(LocaleKeys.leave_reject_hint),
              style: AppText.caption,
            ),
            SizedBox(height: 16.h),
            SharedTextFeild(
              controller: _note,
              hintText: context.tr(LocaleKeys.leave_reason_hint),
              textcolor: Appcolors.black,
              minLines: 3,
              maxLines: 5,
            ),
            if (_error != null) ...[
              SizedBox(height: 8.h),
              Text(
                _error!,
                style: AppText.caption.copyWith(color: Appcolors.errorFg),
              ),
            ],
            SizedBox(height: 16.h),
            Sharedboutton(
              text: context.tr(LocaleKeys.leave_reject),
              color: Appcolors.error,
              width: double.infinity,
              height: 52.h,
              fontsize: 16.sp,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
