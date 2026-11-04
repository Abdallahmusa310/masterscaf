import 'package:flutter/material.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';

/// Filter chip in the app style (white, orange when selected).
class AppChoiceChip extends StatelessWidget {
  const AppChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label, style: AppText.badge),
      selected: selected,
      showCheckmark: false,
      backgroundColor: Appcolors.white,
      selectedColor: Appcolors.orange.withValues(alpha: 0.25),
      side: const BorderSide(color: Appcolors.border),
      onSelected: (_) => onSelected(),
    );
  }
}
