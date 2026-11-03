// lib/features/rating/widgets/my_rating_card.dart
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/rating/data/rating_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Read-only card in Profile: the rating the employee's manager gave them.
class MyRatingCard extends StatefulWidget {
  const MyRatingCard({super.key});

  @override
  State<MyRatingCard> createState() => _MyRatingCardState();
}

class _MyRatingCardState extends State<MyRatingCard> {
  final _repo = RatingRepository();

  EmployeeRating? _rating;
  bool _loading = true;
  String? _error;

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
      final r = await _repo.fetchMine();
      if (!mounted) return;
      setState(() => _rating = r);
    } catch (e) {
      debugPrint('MY RATING ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  BoxDecoration get _cardDecoration => BoxDecoration(
    color: Appcolors.white,
    borderRadius: BorderRadius.circular(14.r),
  );

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Container(
        height: 72.h,
        alignment: Alignment.center,
        decoration: _cardDecoration,
        child: const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Appcolors.orange,
          ),
        ),
      );
    }
    if (_error != null) {
      return Column(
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
      );
    }

    final r = _rating;
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: _cardDecoration,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(LocaleKeys.rating_from_manager),
                  style: AppText.bodyBold,
                ),
                SizedBox(height: 2.h),
                Text(
                  r == null
                      ? context.tr(LocaleKeys.rating_none)
                      : context.tr(
                          LocaleKeys.rating_updated,
                          namedArgs: {
                            'date': westernDigits(
                              DateFormat('d MMM yyyy').format(r.updatedAt),
                            ),
                          },
                        ),
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          if (r != null)
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${r.rating}',
                    style: AppText.h1.copyWith(color: Appcolors.orange),
                  ),
                  TextSpan(text: ' / 10', style: AppText.secondary),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
