import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';

/// Round avatar with the first letters of the first two words of [name].
/// [style] is the text style before the orange color is applied
/// (defaults to the large heading style).
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.radius = 36,
    this.style,
  });

  final String name;
  final double radius;
  final TextStyle? style;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius.r,
      backgroundColor: Appcolors.black,
      child: Text(
        _initials,
        style: (style ?? AppText.h2).copyWith(color: Appcolors.orange),
      ),
    );
  }
}
