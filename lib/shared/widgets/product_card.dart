import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

enum ProductKind { repair, sell }

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.kind,
    required this.title,
    required this.priceLabel,
    required this.heroLabel,
    this.thumbnailUrl,
    required this.authorName,
    this.authorIcon = Icons.eco,
    this.authorRating,
    this.timeAgo,
    this.onTap,
  });

  final ProductKind kind;
  final String title;
  final String priceLabel;
  final String heroLabel;
  final String? thumbnailUrl;
  final String authorName;
  final IconData authorIcon;
  final double? authorRating;
  final String? timeAgo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isRepair = kind == ProductKind.repair;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.cardShadow,
      ),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 192,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (thumbnailUrl != null)
                      CachedNetworkImage(
                        imageUrl: thumbnailUrl!,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: AppColors.cardHero,
                          ),
                        ),
                        errorWidget: (_, _, _) => const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: AppColors.cardHero,
                          ),
                        ),
                      )
                    else
                      const DecoratedBox(
                        decoration: BoxDecoration(gradient: AppColors.cardHero),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _TagPill(
                            label: isRepair ? 'FOR REPAIR' : 'FOR SALE',
                            color: isRepair
                                ? AppColors.accent
                                : AppColors.primary,
                          ),
                          if (thumbnailUrl == null && heroLabel.isNotEmpty)
                            Expanded(
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      heroLabel,
                                      style: AppTypography.cardHero.copyWith(
                                        color: AppColors.primaryOn.withValues(
                                          alpha: 0.8,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            )
                          else
                            const Spacer(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyL.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              priceLabel,
                              style: AppTypography.bodyM.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            if (timeAgo != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                timeAgo!.toUpperCase(),
                                style: AppTypography.caption.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: isRepair
                                      ? AppColors.ecoGreen
                                      : AppColors.softPink,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  authorIcon,
                                  size: 14,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  authorName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodyS.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.star,
                                size: 10,
                                color: AppColors.accent,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                authorRating != null
                                    ? authorRating!.toStringAsFixed(1)
                                    : 'New',
                                style: AppTypography.caption,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.tagOverlay,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            label == 'FOR REPAIR' ? Icons.build : Icons.sell,
            size: 10,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(label, style: AppTypography.tagPill.copyWith(color: color)),
        ],
      ),
    );
  }
}
