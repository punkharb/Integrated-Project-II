import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_brand_header.dart';
import '../../../shared/widgets/avatar_icon_picker.dart';
import '../../../shared/widgets/category_chips.dart';
import '../../../shared/widgets/filter_tabs.dart';
import '../../../shared/widgets/product_card.dart';
import '../../../shared/widgets/refix_bottom_nav.dart';
import '../../../shared/widgets/refix_search_bar.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../ratings/presentation/ratings_providers.dart';
import '../domain/post.dart';
import '../domain/post_status.dart';
import 'post_providers.dart';

enum _FeedFilter { all, repair, sell }

const _categories = <CategoryChip>[
  CategoryChip(id: 'all', label: 'All categories'),
  CategoryChip(id: 'phone', label: '📱 Phones'),
  CategoryChip(id: 'tablet', label: '🖥 Tablets'),
  CategoryChip(id: 'laptop', label: '💻 Laptops'),
  CategoryChip(id: 'computer', label: '🖥 Computers'),
  CategoryChip(id: 'audio', label: '🎧 Audio'),
  CategoryChip(id: 'gaming', label: '🎮 Gaming'),
  CategoryChip(id: 'bicycle', label: '🚲 Bicycles'),
  CategoryChip(id: 'scooter', label: '🛴 Scooters'),
  CategoryChip(id: 'motorcycle', label: '🏍 Motorcycles'),
  CategoryChip(id: 'car', label: '🚗 Cars'),
  CategoryChip(id: 'truck', label: '🚚 Trucks'),
  CategoryChip(id: 'kitchen_major', label: '🍳 Major Kitchen'),
  CategoryChip(id: 'kitchen_small', label: '☕ Small Kitchen'),
  CategoryChip(id: 'laundry', label: '🧺 Laundry'),
  CategoryChip(id: 'plumbing', label: '🚿 Plumbing'),
  CategoryChip(id: 'electrical', label: '💡 Electrical'),
  CategoryChip(id: 'hvac', label: '❄ HVAC'),
  CategoryChip(id: 'roofing', label: '🏠 Roofing'),
  CategoryChip(id: 'alterations', label: '✂ Alterations'),
  CategoryChip(id: 'bag', label: '👜 Bags'),
  CategoryChip(id: 'shoe', label: '👟 Shoes'),
];

final _feedTabProvider = StateProvider<_FeedFilter>((_) => _FeedFilter.all);
final _feedCategoryProvider = StateProvider<String>((_) => 'all');
final _feedQueryProvider = StateProvider<String>((_) => '');

class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider).asData?.value;
    final isMechanic = auth?.role == UserRole.mechanic;

    // Surface a one-shot route-denial message carried by the router's role
    // guard via `?denied=post` (e.g. a mechanic redirected away from
    // /post/new). Show the SnackBar after the first frame, then consume the
    // intent by navigating to the bare /home so it can't re-fire on rebuild.
    if (GoRouterState.of(context).uri.queryParameters['denied'] == 'post') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                "Mechanics can't publish posts.",
                style: AppTypography.bodyM.copyWith(
                  color: AppColors.textInverse,
                ),
              ),
            ),
          );
        context.go(AppRoutes.home);
      });
    }
    final feed = ref.watch(feedStreamProvider);
    final tab = ref.watch(_feedTabProvider);
    final category = ref.watch(_feedCategoryProvider);
    final query = ref.watch(_feedQueryProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBrandHeader(
        actions: [
          if (kDebugMode)
            IconButton(
              tooltip: 'Seed 2 demo posts',
              icon: const Icon(
                Icons.bug_report_outlined,
                color: AppColors.textPrimary,
              ),
              onPressed: auth == null
                  ? null
                  : () => _seedDemoPosts(context, auth.uid),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: feed.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) {
            // During sign-out the auth listener drops `currentUser` to null a
            // tick before in-flight Firestore listeners are cancelled, so the
            // rules reject the read with permission-denied. Render an empty
            // shell instead of the red error state while the router redirects.
            if (e is FirebaseException && e.code == 'permission-denied') {
              return const SizedBox.shrink();
            }
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  friendlyError(e),
                  style: AppTypography.bodyM.copyWith(color: AppColors.error),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          },
          data: (all) {
            final q = query.trim().toLowerCase();
            final filtered = all.where((p) {
              if (tab == _FeedFilter.repair &&
                  p.category != PostCategory.repair) {
                return false;
              }
              if (tab == _FeedFilter.sell && p.category != PostCategory.sell) {
                return false;
              }
              if (category != 'all' && p.tagId != category) {
                return false;
              }
              if (q.isNotEmpty) {
                final hay = '${p.title} ${p.description} ${p.city}'
                    .toLowerCase();
                if (!hay.contains(q)) return false;
              }
              return true;
            }).toList();
            final repairCount = all
                .where((p) => p.category == PostCategory.repair)
                .length;
            final sellCount = all
                .where((p) => p.category == PostCategory.sell)
                .length;

            return CustomScrollView(
              key: const PageStorageKey('feed_screen'),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        RefixSearchBar(
                          placeholder: 'Search broken stuff...',
                          onChanged: (v) =>
                              ref.read(_feedQueryProvider.notifier).state = v,
                        ),
                        const SizedBox(height: 24),
                        FilterTabs<_FeedFilter>(
                          selected: tab,
                          onChanged: (v) =>
                              ref.read(_feedTabProvider.notifier).state = v,
                          items: [
                            const FilterTabItem(
                              value: _FeedFilter.all,
                              label: 'All',
                            ),
                            FilterTabItem(
                              value: _FeedFilter.repair,
                              label: 'For repair',
                              count: repairCount,
                            ),
                            FilterTabItem(
                              value: _FeedFilter.sell,
                              label: 'For sale',
                              count: sellCount,
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: CategoryChipsBar(
                    chips: _categories,
                    selectedId: category,
                    onSelected: (id) =>
                        ref.read(_feedCategoryProvider.notifier).state = id,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
                if (filtered.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          isMechanic
                              ? 'No jobs near you yet'
                              : 'No posts yet — be the first',
                          style: AppTypography.headingM.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverList.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      child: _FeedProductCard(post: filtered[i]),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: RefixBottomNav(
        current: RefixTab.feed,
        isMechanic: isMechanic,
        onPost: () => context.push(AppRoutes.postNew),
        onTap: (t) {
          switch (t) {
            case RefixTab.feed:
              break;
            case RefixTab.jobs:
              context.go(AppRoutes.jobs);
            case RefixTab.chats:
              context.go(AppRoutes.chats);
            case RefixTab.post:
              context.push(AppRoutes.postNew);
            case RefixTab.leaderboard:
              context.push(AppRoutes.ecoLeaderboard);
            case RefixTab.profile:
              context.go(AppRoutes.profile);
          }
        },
      ),
    );
  }
}

Future<void> _seedDemoPosts(BuildContext context, String ownerUid) async {
  final db = FirebaseFirestore.instance;
  final ts = FieldValue.serverTimestamp();
  final demos = [
    {
      'ownerUid': ownerUid,
      'title': 'iPhone 12 — cracked screen, touch works',
      'description':
          'Dropped on tile. Top-left starburst crack + dead pixel cluster. '
          'Touch + FaceID still work. Need screen replacement.',
      'category': 'repair',
      'tagId': 'phone',
      'photos': <String>[],
      'priceMin': 40,
      'priceMax': 80,
      'city': 'Bangkok',
      'status': 'open',
      'createdAt': ts,
      'updatedAt': ts,
    },
    {
      'ownerUid': ownerUid,
      'title': 'Vintage city bike (frame needs love)',
      'description':
          'Old steel frame, rust on chainstay. Wheels true, brakes fine. '
          'Selling cheap if you can refurbish.',
      'category': 'sell',
      'tagId': 'bicycle',
      'photos': <String>[],
      'priceMin': 65,
      'priceMax': 65,
      'city': 'Bangkok',
      'status': 'open',
      'createdAt': ts,
      'updatedAt': ts,
    },
  ];
  try {
    for (final d in demos) {
      await db.collection('posts').add(d);
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Seeded 2 demo posts.')));
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Seed failed: $e')));
  }
}

class _FeedProductCard extends ConsumerWidget {
  const _FeedProductCard({required this.post});
  final Post post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileByUidProvider(post.ownerUid));
    final owner = profile.asData?.value;
    final name = (owner?.displayName.isNotEmpty ?? false)
        ? owner!.displayName
        : 'Anonymous';
    final avatar = kAvatarIcons.firstWhere(
      (a) => a.id == (owner?.avatarId ?? 'food'),
      orElse: () => kAvatarIcons.first,
    );
    // Derive the author's rating live from the `ratings` collection rather
    // than the `users` doc's avgRating/ratingCount — those aggregate fields
    // are never written (no Blaze for an onRating trigger), so reading them
    // would always show "New". Mirrors the profile Reviews section, which
    // also reads ratings directly.
    final ratings = ref
        .watch(ratingsForUidProvider(post.ownerUid))
        .asData
        ?.value;
    final double? authorRating = (ratings != null && ratings.isNotEmpty)
        ? ratings.fold<int>(0, (acc, r) => acc + r.stars) / ratings.length
        : null;
    return ProductCard(
      kind: post.category == PostCategory.sell
          ? ProductKind.sell
          : ProductKind.repair,
      title: post.title,
      priceLabel: post.priceMin == post.priceMax
          ? '\$${post.priceMin.toStringAsFixed(0)}'
          : '\$${post.priceMin.toStringAsFixed(0)}–${post.priceMax.toStringAsFixed(0)}',
      heroLabel: _heroLabel(post.title),
      thumbnailUrl: post.photos.isEmpty ? null : post.photos.first,
      authorName: name,
      authorIcon: avatar.icon,
      authorRating: authorRating,
      timeAgo: _timeAgo(post.createdAt),
      onTap: () => context.push('/post/${post.id}'),
    );
  }

  static String _heroLabel(String title) {
    final word = title.split(RegExp(r'[\s—-]+')).first;
    return word.length > 12 ? word.substring(0, 12) : word;
  }

  static String _timeAgo(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inSeconds < 60) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} hr ago';
    if (d.inDays < 30) return '${d.inDays} days ago';
    return '${(d.inDays / 30).floor()} mo ago';
  }
}
