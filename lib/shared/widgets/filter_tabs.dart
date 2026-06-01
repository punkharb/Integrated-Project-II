import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

class FilterTabItem<T> {
  final T value;
  final String label;
  final int? count;
  const FilterTabItem({required this.value, required this.label, this.count});
}

class FilterTabs<T> extends StatelessWidget {
  const FilterTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
  });

  final List<FilterTabItem<T>> items;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 24),
            _Tab(
              item: items[i],
              active: items[i].value == selected,
              onTap: () => onChanged(items[i].value),
            ),
          ],
        ],
      ),
    );
  }
}

class _Tab<T> extends StatefulWidget {
  const _Tab({required this.item, required this.active, required this.onTap});

  final FilterTabItem<T> item;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_Tab<T>> createState() => _TabState<T>();
}

class _TabState<T> extends State<_Tab<T>> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final active = widget.active;
    // Inactive tabs gain a soft pill background + pointer cursor on hover
    // (web). The active tab keeps its underline and ignores hover.
    final showPill = _hovered && !active;
    // 48dp hit area (WCAG 2.2 AA). Text + count badge are pinned to the
    // bottom-left so the visible position and underline placement stay put —
    // the extra height is invisible padding above the label that grows the
    // tap region.
    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        hoverColor: Colors.transparent,
        onHover: (h) => setState(() => _hovered = h),
        child: SizedBox(
          height: 48,
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: showPill
                        ? AppColors.surfaceAlt
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.label,
                        style: AppTypography.tab.copyWith(
                          color: active
                              ? AppColors.primary
                              : (_hovered
                                    ? AppColors.primary
                                    : AppColors.textMuted),
                        ),
                      ),
                      if (item.count != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: showPill
                                ? AppColors.surface
                                : AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            '${item.count}',
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (active)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: -10,
                    child: Container(
                      height: 2,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
