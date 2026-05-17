import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_brand_header.dart';
import '../../../shared/widgets/category_chips.dart';
import '../../../shared/widgets/filter_tabs.dart';
import '../../../shared/widgets/product_card.dart';
import '../../../shared/widgets/refix_bottom_nav.dart';
import '../../../shared/widgets/refix_search_bar.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/post_status.dart';
import 'post_providers.dart';

enum _FeedFilter { all, repair, sell }

const _categories = <CategoryChip>[
  CategoryChip(id: 'all', label: 'All categories'),
  CategoryChip(id: 'phones', label: 'Phones'),
  CategoryChip(id: 'laptops', label: 'Laptops'),
  CategoryChip(id: 'watches', label: '⌚ Watches'),
  CategoryChip(id: 'bikes', label: '🚲 Bikes'),
  CategoryChip(id: 'home', label: '🏠 Home'),
];

final _feedTabProvider = StateProvider<_FeedFilter>((_) => _FeedFilter.all);
final _feedCategoryProvider = StateProvider<String>((_) => 'all');

class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider).asData?.value;
    final isMechanic = auth?.role == UserRole.mechanic;
    final feed = ref.watch(feedStreamProvider);
    final tab = ref.watch(_feedTabProvider);
    final category = ref.watch(_feedCategoryProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppBrandHeader(),
      body: SafeArea(
        top: false,
        child: feed.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Could not load feed.\n$e',
                style: AppTypography.bodyM.copyWith(color: AppColors.error),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (all) {
            final filtered = all.where((p) {
              if (tab == _FeedFilter.repair &&
                  p.category != PostCategory.repair) {
                return false;
              }
              if (tab == _FeedFilter.sell && p.category != PostCategory.sell) {
                return false;
              }
              return true;
            }).toList();
            final repairCount = all
                .where((p) => p.category == PostCategory.repair)
                .length;
            final sellCount = all
                .where((p) => p.category == PostCategory.sell)
                .length;

            return ListView(
              padding: EdgeInsets.zero,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const RefixSearchBar(
                        placeholder: 'Search broken stuff...',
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
                CategoryChipsBar(
                  chips: _categories,
                  selectedId: category,
                  onSelected: (id) =>
                      ref.read(_feedCategoryProvider.notifier).state = id,
                ),
                const SizedBox(height: 32),
                if (filtered.isEmpty)
                  Padding(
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
                  )
                else
                  ...filtered.map(
                    (p) => Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      child: ProductCard(
                        kind: p.category == PostCategory.sell
                            ? ProductKind.sell
                            : ProductKind.repair,
                        title: p.title,
                        priceLabel: p.priceMin == p.priceMax
                            ? '\$${p.priceMin.toStringAsFixed(0)}'
                            : '\$${p.priceMin.toStringAsFixed(0)}–${p.priceMax.toStringAsFixed(0)}',
                        heroLabel: _heroLabel(p.title),
                        thumbnailUrl: p.photos.isEmpty ? null : p.photos.first,
                        authorName: 'Someone',
                        authorRating: null,
                        timeAgo: _timeAgo(p.createdAt),
                        onTap: () => context.push('/post/${p.id}'),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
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

  String _heroLabel(String title) {
    final word = title.split(RegExp(r'[\s—-]+')).first;
    return word.length > 12 ? word.substring(0, 12) : word;
  }

  String _timeAgo(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 60) return '${d.inMinutes}m';
    if (d.inHours < 24) return '${d.inHours}h';
    return '${d.inDays}d';
  }
}
