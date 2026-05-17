import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/post.dart';
import '../domain/post_status.dart';
import 'new_post_controller.dart';
import 'post_providers.dart';

class RepairDetailsScreen extends ConsumerWidget {
  const RepairDetailsScreen({super.key, required this.postId});
  final String postId;

  Future<void> _accept(BuildContext context, WidgetRef ref, Post p) async {
    final biometric = ref.read(biometricServiceProvider);
    final available = await biometric.isAvailable();
    if (available) {
      final res = await biometric.confirm(reason: 'Confirm to accept this job');
      if (!res.ok) return;
    }
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    await ref.read(postRepositoryProvider).acceptByMechanic(p.id, uid);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Job accepted')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stream = ref.watch(postByIdProvider(postId));
    final auth = ref.watch(authStateProvider).asData?.value;
    final isMechanic = auth?.role == UserRole.mechanic;
    final isOwner = auth?.uid == stream.asData?.value?.ownerUid;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppTopBar(title: 'Repair Details'),
      body: stream.when(
        data: (p) {
          if (p == null) {
            return const Center(child: Text('Post not found'));
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.l),
            children: [
              if (p.photos.isNotEmpty)
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.l),
                    child: CachedNetworkImage(
                      imageUrl: p.photos.first,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.l),
              Text(p.title, style: AppTypography.displayM),
              const SizedBox(height: 4),
              Text('${p.city} • ${p.status.label}', style: AppTypography.bodyM),
              const SizedBox(height: AppSpacing.l),
              Text(
                '\$${p.priceMin.toStringAsFixed(0)} – '
                '\$${p.priceMax.toStringAsFixed(0)}',
                style: AppTypography.headingL.copyWith(
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.l),
              Text(p.description, style: AppTypography.bodyL),
              const SizedBox(height: AppSpacing.xxl),
              if (isMechanic && p.status == PostStatus.open)
                PrimaryButton(
                  label: 'Accept job',
                  onPressed: () => _accept(context, ref, p),
                ),
              if (isOwner && p.status == PostStatus.open) ...[
                SecondaryButton(
                  label: 'Cancel post',
                  onPressed: () => ref
                      .read(postRepositoryProvider)
                      .updateStatus(p.id, PostStatus.cancelled),
                ),
              ],
              if (p.status == PostStatus.matched ||
                  p.status == PostStatus.inProgress) ...[
                PrimaryButton(
                  label: 'Open chat',
                  onPressed: () => context.push('/chat/${p.id}'),
                ),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
      ),
    );
  }
}
