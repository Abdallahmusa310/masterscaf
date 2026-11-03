import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Centered spinner for a screen that is loading for the first time.
class PageLoading extends StatelessWidget {
  const PageLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 64.h),
      child: const Center(
        child: CircularProgressIndicator(color: Appcolors.orange),
      ),
    );
  }
}

/// Error message with a Retry button.
class PageError extends StatelessWidget {
  const PageError({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ErrorBanner(message: message),
        TextButton(
          onPressed: onRetry,
          child: Text(context.tr(LocaleKeys.common_retry), style: AppText.link),
        ),
      ],
    );
  }
}

/// Same as [PageLoading], for screens built with slivers
/// (CustomScrollView).
class SliverPageLoading extends StatelessWidget {
  const SliverPageLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const SliverFillRemaining(
      hasScrollBody: false,
      child: Center(child: CircularProgressIndicator(color: Appcolors.orange)),
    );
  }
}

/// Same as [PageError], for screens built with slivers.
class SliverPageError extends StatelessWidget {
  const SliverPageError({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: PageError(message: message, onRetry: onRetry),
        ),
      ),
    );
  }
}
