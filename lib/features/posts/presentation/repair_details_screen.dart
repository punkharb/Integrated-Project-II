import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: NewPostAppBar(),
      body: stream.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (p) {
          if (p == null) {
            return const Center(child: Text('Post not found'));
          }
          final isRepair = p.category == PostCategory.repair;
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              // Hero with tag pill overlay
              AspectRatio(
                aspectRatio: 1.05,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: const Color(0xFFF1EEE3),
                      child: p.photos.isEmpty
                          ? const SizedBox.shrink()
                          : CachedNetworkImage(
                              imageUrl: p.photos.first,
                              fit: BoxFit.cover,
                            ),
                    ),
                    Positioned(
                      top: 16,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.tagOverlay,
                          borderRadius: BorderRadius.circular(9999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isRepair ? Icons.build : Icons.sell,
                              size: 10,
                              color: isRepair
                                  ? AppColors.accent
                                  : AppColors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isRepair ? 'FOR REPAIR' : 'FOR SALE',
                              style: AppTypography.tagPill.copyWith(
                                color: isRepair
                                    ? AppColors.accent
                                    : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.title,
                      style: GoogleFonts.instrumentSerif(
                        fontSize: 32,
                        height: 36 / 32,
                        color: const Color(0xFF1A3A2A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(9999),
                          ),
                          child: Text(
                            p.status.label,
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(p.city, style: AppTypography.bodyM),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      p.priceMin == p.priceMax
                          ? '\$${p.priceMin.toStringAsFixed(0)}'
                          : '\$${p.priceMin.toStringAsFixed(0)}–${p.priceMax.toStringAsFixed(0)}',
                      style: GoogleFonts.libreCaslonText(
                        fontSize: 32,
                        height: 40 / 32,
                        color: const Color(0xFF032416),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(height: 1, color: const Color(0x4DC1C8C2)),
                    const SizedBox(height: 16),
                    Text(
                      'DESCRIPTION',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: const Color(0xFF424843),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      p.description,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        height: 24 / 16,
                        color: const Color(0xFF1C1C15),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: stream.asData?.value == null
          ? null
          : _ActionBar(
              post: stream.asData!.value!,
              ref: ref,
              ctx: context,
              accept: _accept,
              isMechanic: isMechanic,
              isOwner: auth?.uid == stream.asData?.value?.ownerUid,
            ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.post,
    required this.ref,
    required this.ctx,
    required this.accept,
    required this.isMechanic,
    required this.isOwner,
  });

  final Post post;
  final WidgetRef ref;
  final BuildContext ctx;
  final Future<void> Function(BuildContext, WidgetRef, Post) accept;
  final bool isMechanic;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    if (post.status == PostStatus.cancelled) return const SizedBox.shrink();
    final showAccept = isMechanic && post.status == PostStatus.open;
    final showCancel = isOwner && post.status == PostStatus.open;
    final showChat =
        post.status == PostStatus.matched ||
        post.status == PostStatus.inProgress;
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      child: Row(
        children: [
          if (showCancel)
            Expanded(
              child: SizedBox(
                height: 58,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.border, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => ref
                      .read(postRepositoryProvider)
                      .updateStatus(post.id, PostStatus.cancelled),
                  child: Text(
                    'Cancel post',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
          if (showCancel && (showAccept || showChat)) const SizedBox(width: 16),
          if (showAccept)
            Expanded(
              child: SizedBox(
                height: 58,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => accept(ctx, ref, post),
                  child: Text(
                    'Accept job',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentOn,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
          if (showChat && !showAccept)
            Expanded(
              child: SizedBox(
                height: 58,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => ctx.push('/chat/${post.id}'),
                  child: Text(
                    'Open chat',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryOn,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
