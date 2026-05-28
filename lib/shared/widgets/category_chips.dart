import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

class CategoryChip {
  final String id;
  final String label;
  const CategoryChip({required this.id, required this.label});
}

class CategoryChipsBar extends StatelessWidget {
  const CategoryChipsBar({
    super.key,
    required this.chips,
    required this.selectedId,
    required this.onSelected,
  });

  final List<CategoryChip> chips;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    // Bar height bumped 38 -> 48 for WCAG 2.2 AA tap target. Chip pill keeps
    // its original padding (h20/v11 => 38dp tall) and centers inside; the
    // surrounding transparent area is part of the InkWell hit zone.
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final c = chips[i];
          final on = c.id == selectedId;
          return Semantics(
            button: true,
            selected: on,
            label: c.label,
            child: SizedBox(
              height: 48,
              child: Center(
                child: Material(
                  color: on ? AppColors.primary : AppColors.surface,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: on ? AppColors.primary : AppColors.border,
                    ),
                  ),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => onSelected(c.id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 11,
                      ),
                      child: Text(
                        c.label,
                        style: AppTypography.chip.copyWith(
                          color: on ? AppColors.primaryOn : AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
