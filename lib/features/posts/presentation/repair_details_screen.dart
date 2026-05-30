import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/errors/error_messages.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/onboarding_controller.dart';
import '../../chat/data/chat_firestore_datasource.dart';
import '../../chat/presentation/chat_providers.dart';
import '../../eco/domain/eco_impact.dart';
import '../../eco/presentation/eco_controller.dart';
import '../../jobs/presentation/job_providers.dart';
import '../../jobs/presentation/quote_dialog.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../ratings/presentation/ratings_providers.dart';
import '../domain/post.dart';
import '../domain/post_status.dart';
import 'new_post_controller.dart';
import 'post_providers.dart';

/// Strips the dash-suffix description from a post title for the giant
/// faded backdrop in the hero (Figma 35:2992). E.g. "Pixel 7 — won't
/// charge" -> "Pixel 7". Falls back to the full title if no dash.
String _heroBackdropText(String title) {
  final dash = title.indexOf('—');
  if (dash < 0) return title;
  return title.substring(0, dash).trim();
}

class RepairDetailsScreen extends ConsumerWidget {
  const RepairDetailsScreen({super.key, required this.postId});
  final String postId;

  Future<void> _requestRepair(
    BuildContext context,
    WidgetRef ref,
    Post p, {
    double? quotedPrice,
  }) async {
    try {
      await _requestRepairInner(context, ref, p, quotedPrice: quotedPrice);
    } catch (e, st) {
      debugPrint('rr UNCAUGHT: $e\n$st');
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    }
  }

  Future<void> _requestRepairInner(
    BuildContext context,
    WidgetRef ref,
    Post p, {
    double? quotedPrice,
  }) async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;

    final db = FirebaseFirestore.instance;
    final chatId = ChatFirestoreDatasource.pairChatId(p.ownerUid, uid);

    // Probe pair-chat existence (drives PIN skip only — accept still runs).
    bool chatExists = false;
    try {
      final chatSnap = await db.collection('chats').doc(chatId).get();
      chatExists = chatSnap.exists;
      debugPrint('rr probe chatId=$chatId exists=$chatExists');
    } catch (e) {
      debugPrint('rr probe FAILED: $e');
    }
    if (!context.mounted) return;

    // Re-fetch fresh post to read live matchedMechanicUid.
    final freshSnap = await db.collection('posts').doc(p.id).get();
    if (!context.mounted) return;
    final freshMatched = freshSnap.data()?['matchedMechanicUid'] as String?;
    if (freshMatched != null && freshMatched != uid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Another mechanic already took this.')),
      );
      return;
    }

    final agreedPrice =
        quotedPrice ?? ((p.priceMin + p.priceMax) / 2).roundToDouble();
    final postAlreadyMine = freshMatched == uid;

    // PIN only on first ever repair request to this customer.
    // Re-requesting on a new post when a chat already exists → no PIN.
    if (!chatExists && !postAlreadyMine) {
      final pinSvc = ref.read(pinServiceProvider);
      final hasPin = await pinSvc.hasPin();
      if (!context.mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _PinPromptDialog(create: !hasPin),
      );
      if (ok != true) return;
      if (!context.mounted) return;
    }

    // Always claim THIS post + create THIS job, unless we already own it.
    if (!postAlreadyMine) {
      final acceptRes = await ref
          .read(postRepositoryProvider)
          .acceptByMechanic(p.id, uid);
      if (!context.mounted) return;
      final acceptErr = acceptRes.fold<String?>((f) => f.message, (_) => null);
      if (acceptErr != null) {
        // ignore: avoid_print
        print('repair_details: acceptByMechanic failure: $acceptErr');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not request repair: $acceptErr')),
        );
        return;
      }

      final jobRes = await ref
          .read(jobRepositoryProvider)
          .createFromMatch(
            postId: p.id,
            customerUid: p.ownerUid,
            mechanicUid: uid,
            title: p.title,
            agreedPrice: agreedPrice,
          );
      if (!context.mounted) return;
      final jobErr = jobRes.fold<String?>((f) => f.message, (_) => null);
      if (jobErr != null) {
        // ignore: avoid_print
        print('repair_details: createFromMatch failure: $jobErr');
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(jobErr)));
        return;
      }
    }

    // Open-or-create pair chat (idempotent).
    final chatRes = await ref
        .read(chatRepositoryProvider)
        .openOrCreate(postId: p.id, customerUid: p.ownerUid, mechanicUid: uid);
    if (!context.mounted) return;
    final chatErr = chatRes.fold<String?>((f) => f.message, (_) => null);
    if (chatErr != null) {
      // ignore: avoid_print
      print('repair_details: chat openOrCreate failure: $chatErr');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(chatErr)));
      return;
    }
    final chat = chatRes.getOrElse(() => throw StateError('unreachable'));

    // System bubble per-post: announces THIS specific repair request.
    // Fires every time mechanic takes a new post for this customer.
    if (!postAlreadyMine) {
      final mechanicName =
          ref.read(authStateProvider).asData?.value?.displayName ??
          'A mechanic';
      final displayName = mechanicName.trim().isEmpty
          ? 'A mechanic'
          : mechanicName;
      final quote = agreedPrice.round();
      final isSell = p.category == PostCategory.sell;
      final text = isSell
          ? '🛒 $displayName wants to buy your ${p.title} — offered \$$quote.'
          : '🔧 $displayName wants to fix your ${p.title} — quoted at \$$quote.';
      await ref
          .read(chatRepositoryProvider)
          .sendMessage(
            chatId: chat.id,
            senderUid: uid,
            text: text,
            isSystem: true,
          );
      if (!context.mounted) return;
    }

    debugPrint('rr navigating to /chat/${chat.id}');
    context.push('/chat/${chat.id}');
  }

  Future<void> _showOverflow(
    BuildContext context,
    WidgetRef ref,
    Post p,
    bool isOwner,
  ) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            if (isOwner && p.status == PostStatus.open) ...[
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit post'),
                onTap: () => Navigator.pop(sheetCtx, 'edit'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.cancel_outlined,
                  color: AppColors.error,
                ),
                title: const Text('Cancel post'),
                onTap: () => Navigator.pop(sheetCtx, 'cancel'),
              ),
            ],
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: const Text('Report post'),
              onTap: () => Navigator.pop(sheetCtx, 'report'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!context.mounted || choice == null) return;
    switch (choice) {
      case 'edit':
        context.push('/post/${p.id}/edit');
      case 'cancel':
        await ref
            .read(postRepositoryProvider)
            .updateStatus(p.id, PostStatus.cancelled);
        if (context.mounted) context.go(AppRoutes.home);
      case 'report':
        if (context.mounted) context.push(AppRoutes.report);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stream = ref.watch(postByIdProvider(postId));
    final auth = ref.watch(authStateProvider).asData?.value;
    final isMechanic = auth?.role == UserRole.mechanic;

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBodyBehindAppBar: true,
      body: stream.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(friendlyError(e))),
        data: (p) {
          if (p == null) return const Center(child: Text('Post not found'));
          final isRepair = p.category == PostCategory.repair;
          final priceLabel = p.priceMin == p.priceMax
              ? '\$${p.priceMax.toStringAsFixed(0)}'
              : '\$${(((p.priceMin + p.priceMax) / 2).round())}';
          return CustomScrollView(
            key: const PageStorageKey('repair_details_screen'),
            slivers: [
              SliverToBoxAdapter(
                child: AspectRatio(
                  aspectRatio: 1.05,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Figma 35:2989 hero — dark green panel with the
                      // post title rendered HUGE behind everything else.
                      DecoratedBox(
                        decoration: const BoxDecoration(
                          color: Color(0xFF1A3A2A),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Opacity(
                              opacity: 0.2,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _heroBackdropText(p.title),
                                  maxLines: 2,
                                  style: GoogleFonts.inter(
                                    fontSize: 96,
                                    height: 96 / 96,
                                    letterSpacing: -2,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (p.photos.isNotEmpty) _PhotoGallery(photos: p.photos),
                      SafeArea(
                        bottom: false,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                _HeroIconButton(
                                  icon: Icons.arrow_back_ios_new,
                                  onTap: () => context.pop(),
                                ),
                                const Spacer(),
                                _HeroIconButton(
                                  icon: Icons.more_horiz,
                                  onTap: () => _showOverflow(
                                    context,
                                    ref,
                                    p,
                                    auth?.uid == p.ownerUid,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 16.2,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            width: 48,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(9999),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Transform.translate(
                  offset: const Offset(0, -16),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(32),
                        topRight: Radius.circular(32),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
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
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Transform.translate(
                  offset: const Offset(0, -16),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.background,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.instrumentSerif(
                              fontSize: 30,
                              height: 36 / 30,
                              color: const Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            priceLabel,
                            style: GoogleFonts.inter(
                              fontSize: 24,
                              height: 36 / 24,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF244535),
                            ),
                          ),
                          const SizedBox(height: 16),
                          _OwnerCard(uid: p.ownerUid),
                          const SizedBox(height: 24),
                          Container(height: 1, color: const Color(0x4DC1C8C2)),
                          const SizedBox(height: 16),
                          Text(
                            'DESCRIPTION',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              height: 15 / 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                              color: const Color(0xFF9CA3AF),
                            ),
                          ),
                          const SizedBox(height: 11.25),
                          Text(
                            p.description,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              height: 22.75 / 14,
                              color: const Color(0xFF374151),
                            ),
                          ),
                          const SizedBox(height: 24),
                          if (p.tagId.isNotEmpty)
                            _EcoImpactCard(tagId: p.tagId),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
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
              requestRepair: (ctx, ref, post, {double? quotedPrice}) =>
                  _requestRepair(ctx, ref, post, quotedPrice: quotedPrice),
              isMechanic: isMechanic,
              isOwner: auth?.uid == stream.asData?.value?.ownerUid,
            ),
    );
  }
}

class _HeroIconButton extends StatelessWidget {
  const _HeroIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.2),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 20, color: Colors.white),
        ),
      ),
    );
  }
}

class _OwnerCard extends ConsumerWidget {
  const _OwnerCard({required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileByUidProvider(uid));
    final eco = ref.watch(ecoForUidProvider(uid));
    final p = profile.asData?.value;
    final transactions = eco.asData?.value.itemsSavedCount ?? 0;
    final avatar = kAvatarIcons.firstWhere(
      (a) => a.id == (p?.avatarId ?? 'food'),
      orElse: () => kAvatarIcons.first,
    );
    final ratingsList =
        ref.watch(ratingsForUidProvider(uid)).asData?.value ?? const [];
    final double? rating = ratingsList.isEmpty
        ? null
        : ratingsList.fold<int>(0, (s, r) => s + r.stars) /
            ratingsList.length;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFF3F4F6)),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            offset: Offset(0, 1),
            blurRadius: 1,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(17, 17, 17, 17),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: Color(0xFFE1EDE4),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(avatar.icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (p?.displayName.isNotEmpty ?? false)
                        ? p!.displayName
                        : 'Anonymous',
                    style: GoogleFonts.libreCaslonText(
                      fontSize: 16,
                      height: 24 / 16,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (rating != null)
                    Row(
                      children: [
                        const Icon(
                          Icons.star,
                          size: 12,
                          color: Color(0xFFC4A000),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${rating.toStringAsFixed(1)} · $transactions transactions',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            height: 16 / 12,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      'No ratings yet',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        height: 16 / 12,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE5E7EB)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => context.push('/profile/$uid'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 7,
                    ),
                    child: Text(
                      'View',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        height: 20 / 14,
                        color: const Color(0xFF374151),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EcoImpactCard extends StatelessWidget {
  const _EcoImpactCard({required this.tagId});
  final String tagId;

  @override
  Widget build(BuildContext context) {
    final co2 = ecoCo2For(tagId);
    final jakarta = GoogleFonts.plusJakartaSans;
    return DecoratedBox(
      decoration: BoxDecoration(
        // Figma 35:3035 — soft green tint, no border.
        color: const Color(0x80E1EDE4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D000000),
                    offset: Offset(0, 1),
                    blurRadius: 1,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.eco, color: Color(0xFF244535), size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ECO IMPACT',
                    style: jakarta(
                      fontSize: 10,
                      height: 15 / 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: const Color(0xB31A3A2A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '≈ ${co2.toStringAsFixed(0)} kg CO₂e saved',
                    style: jakarta(
                      fontSize: 20,
                      height: 28 / 20,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1A3A2A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'vs. buying a new equivalent. Repairing extends life by ~3 years on average.',
                    style: jakarta(
                      fontSize: 12,
                      height: 19.5 / 12,
                      color: const Color(0xCC1A3A2A),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.post,
    required this.ref,
    required this.ctx,
    required this.requestRepair,
    required this.isMechanic,
    required this.isOwner,
  });

  final Post post;
  final WidgetRef ref;
  final BuildContext ctx;
  final Future<void> Function(
    BuildContext,
    WidgetRef,
    Post, {
    double? quotedPrice,
  })
  requestRepair;
  final bool isMechanic;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    if (post.status == PostStatus.cancelled) return const SizedBox.shrink();
    // Accept rules:
    //   mechanic → can take any open post (repair work or resale)
    //   customer → can only buy sell posts (no fixing own / others')
    //   owner    → never accepts their own post
    final isSell = post.category == PostCategory.sell;
    final canTake = !isOwner && (isMechanic || isSell);
    final showAccept = canTake && post.status == PostStatus.open;
    final showChat =
        post.status == PostStatus.matched ||
        post.status == PostStatus.inProgress;
    if (!showAccept && !showChat) return const SizedBox.shrink();
    final acceptLabel = isSell ? 'Buy it' : 'Quote this job';
    const buttonBg = Color(0xFF244535);
    final buttonStyle = GoogleFonts.inter(
      fontSize: 18,
      height: 28 / 18,
      fontWeight: FontWeight.w700,
      color: Colors.white,
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xCCFFFFFF), // rgba(255,255,255,0.8)
        border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 17, 24, 40),
        child: Row(
          children: [
            if (showAccept)
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: buttonBg,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1A000000),
                          offset: Offset(0, 10),
                          blurRadius: 15,
                          spreadRadius: -3,
                        ),
                        BoxShadow(
                          color: Color(0x1A000000),
                          offset: Offset(0, 4),
                          blurRadius: 6,
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          if (!isSell) {
                            final price = await showQuoteSheet(
                              context: ctx,
                              post: post,
                            );
                            if (price == null) return;
                            if (!ctx.mounted) return;
                            await requestRepair(
                              ctx,
                              ref,
                              post,
                              quotedPrice: price,
                            );
                          } else {
                            await requestRepair(ctx, ref, post);
                          }
                        },
                        child: Center(
                          child: Text(acceptLabel, style: buttonStyle),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (showChat && !showAccept)
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: buttonBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: post.matchedMechanicUid == null
                            ? null
                            : () => ctx.push(
                                '/chat/${ChatFirestoreDatasource.pairChatId(post.ownerUid, post.matchedMechanicUid!)}',
                              ),
                        child: Center(
                          child: Text('Open chat', style: buttonStyle),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PhotoGallery extends StatefulWidget {
  const _PhotoGallery({required this.photos});
  final List<String> photos;

  @override
  State<_PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<_PhotoGallery> {
  final PageController _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openViewer(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) =>
            PhotoViewer(photos: widget.photos, initialIndex: _index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasMany = widget.photos.length > 1;
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: widget.photos.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (_, i) {
            return Semantics(
              button: true,
              label: 'Photo ${i + 1} of ${widget.photos.length}, tap to zoom',
              child: GestureDetector(
                onTap: () => _openViewer(context),
                child: CachedNetworkImage(
                  imageUrl: widget.photos[i],
                  fit: BoxFit.cover,
                ),
              ),
            );
          },
        ),
        if (hasMany)
          Positioned(
            left: 0,
            right: 0,
            bottom: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.photos.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 8 : 6,
                  height: active ? 8 : 6,
                  decoration: BoxDecoration(
                    color: active
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.4),
                    shape: BoxShape.circle,
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }
}

class _PinPromptDialog extends ConsumerStatefulWidget {
  const _PinPromptDialog({this.create = false});

  /// When true, the dialog acts as a one-time PIN setup: the entered 6
  /// digits are persisted via [PinService.setPin] instead of verified.
  /// When false (default), the dialog verifies an existing PIN.
  final bool create;

  @override
  ConsumerState<_PinPromptDialog> createState() => _PinPromptDialogState();
}

class _PinPromptDialogState extends ConsumerState<_PinPromptDialog> {
  String _entry = '';
  String? _error;
  bool _busy = false;

  Future<void> _onDigit(int d) async {
    if (_busy || _entry.length >= 6) return;
    setState(() {
      _entry = '$_entry$d';
      _error = null;
    });
    if (_entry.length == 6) {
      setState(() => _busy = true);
      final pinSvc = ref.read(pinServiceProvider);
      if (widget.create) {
        await pinSvc.setPin(_entry);
        if (!mounted) return;
        Navigator.of(context).pop(true);
        return;
      }
      final ok = await pinSvc.verifyPin(_entry);
      if (!mounted) return;
      if (ok) {
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _entry = '';
          _error = 'Wrong PIN — try again';
          _busy = false;
        });
      }
    }
  }

  void _onBackspace() {
    if (_busy || _entry.isEmpty) return;
    setState(() {
      _entry = _entry.substring(0, _entry.length - 1);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.create ? 'Create your PIN' : 'Enter your PIN';
    final subtitle = widget.create
        ? 'Choose a 6-digit PIN to confirm sensitive actions.'
        : null;
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: AppTypography.headingM)),
                Semantics(
                  button: true,
                  label: 'Cancel',
                  child: IconButton(
                    icon: const Icon(Icons.close),
                    color: AppColors.textPrimary,
                    onPressed: _busy
                        ? null
                        : () => Navigator.of(context).pop(false),
                  ),
                ),
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  subtitle,
                  style: AppTypography.bodyM.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            PinDots(length: 6, filled: _entry.length),
            const SizedBox(height: 12),
            SizedBox(
              height: 20,
              child: _error == null
                  ? const SizedBox.shrink()
                  : Text(
                      _error!,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.error,
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            NumericKeypad(onDigit: _onDigit, onBackspace: _onBackspace),
          ],
        ),
      ),
    );
  }
}
