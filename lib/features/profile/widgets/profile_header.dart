import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/initials_avatar.dart';

/// Avatar with initials, name and the role label.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.name, required this.roleLabel});

  final String name;
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InitialsAvatar(name: name),
        SizedBox(height: 12.h),
        Text(name, textAlign: TextAlign.center, style: AppText.h2),
        if (roleLabel.isNotEmpty) Text(roleLabel, style: AppText.secondary),
      ],
    );
  }
}
