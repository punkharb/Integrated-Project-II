import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/errors/error_messages.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/chat_theme.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../profile/presentation/profile_providers.dart';
import '../domain/eco_impact.dart';

const _kRank1Accent = Color(0xFFFD9670);
const _kRank1Number = Color(0xFF752D0F);
const _kRank2Avatar = Color(0xFFFFDBCF);
const _kRank2Plinth = Color(0x1A984627);
const _kRank3Avatar = Color(0xFFD4E7D7);
const _kRank3Plinth = Color(0x0D132219);
const _kPodiumAvatarBg = Color(0xFFD9E6D5);
const _kPodiumAvatarRing = Color(0xFFFFFFFF);
const _kRow1Number = Color(0xFF132219);
const _kHighlightBg = Color(0xFFEFF8EA);
const _kHighlightText = Color(0xFF244535);
const _kListTextHeading = Color(0xFF032416);
const _kCO2Color = Color(0xFF984627);

class LeaderboardEntry {
  final String uid;
  final String displayName;
  final int itemsSaved;
  final double co2SavedKg;
  const LeaderboardEntry({
    required this.uid,
    required this.displayName,
    required this.itemsSaved,
    required this.co2SavedKg,
  });
}

final leaderboardProvider = StreamProvider.autoDispose<List<LeaderboardEntry>>((
  ref,
) {
  final db = FirebaseFirestore.instance;
  return db
      .collection('posts')
      .where('status', isEqualTo: 'done')
      .snapshots()
      .asyncMap((snap) async {
        final counts = <String, int>{};
        final co2 = <String, double>{};
        for (final d in snap.docs) {
          final data = d.data();
          final owner = data['ownerUid'] as String?;
          final mech = data['matchedMechanicUid'] as String?;
          final tag = data['tagId'] as String? ?? '';
          final perItem = ecoCo2For(tag);
          if (owner != null && owner.isNotEmpty) {
            counts[owner] = (counts[owner] ?? 0) + 1;
            co2[owner] = (co2[owner] ?? 0) + perItem;
          }
          if (mech != null && mech.isNotEmpty) {
            counts[mech] = (counts[mech] ?? 0) + 1;
            co2[mech] = (co2[mech] ?? 0) + perItem;
          }
        }
        final ranked = co2.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final topN = ranked.take(20).toList();
        if (topN.isEmpty) return const <LeaderboardEntry>[];
        final ids = topN.map((e) => e.key).toList();
        final entries = <LeaderboardEntry>[];
        for (var i = 0; i < ids.length; i += 30) {
          final chunk = ids.skip(i).take(30).toList();
          final users = await db
              .collection('users')
              .where(FieldPath.documentId, whereIn: chunk)
              .get();
          for (final u in users.docs) {
            entries.add(
              LeaderboardEntry(
                uid: u.id,
                displayName: u.data()['displayName'] as String? ?? 'User',
                itemsSaved: counts[u.id] ?? 0,
                co2SavedKg: co2[u.id] ?? 0,
              ),
            );
          }
        }
        entries.sort((a, b) => b.co2SavedKg.compareTo(a.co2SavedKg));
        return entries;
      });
});

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lb = ref.watch(leaderboardProvider);
    final auth = ref.watch(authStateProvider).asData?.value;
    final isMechanic = auth?.role == UserRole.mechanic;
    final meUid = auth?.uid;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const AppBrandHeader(),
            Expanded(
              child: lb.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text(friendlyError(e))),
                data: (items) {
                  if (items.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'No completed posts yet — be the first.',
                          style: AppTypography.bodyM,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  final top3 = items.take(3).toList();
                  final rest = items;
                  return CustomScrollView(
                    key: const PageStorageKey('leaderboard'),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          AppSpacing.xxl,
                          AppSpacing.xl,
                          AppSpacing.xxl,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate.fixed([
                            Center(
                              child: Text(
                                'Leaderboard',
                                style: GoogleFonts.libreCaslonText(
                                  fontSize: 32,
                                  height: 40 / 32,
                                  color: _kListTextHeading,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s),
                            Center(
                              child: Text(
                                'Ranked by kg CO₂e saved this season.',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  height: 16 / 12,
                                  fontWeight: FontWeight.w700,
                                  color: ChatColors.label,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxl),
                            _Podium(top3: top3, meUid: meUid, ref: ref),
                            const SizedBox(height: AppSpacing.xxl),
                            _RankList(items: rest, meUid: meUid, ref: ref),
                          ]),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: RefixBottomNav(
        current: RefixTab.leaderboard,
        isMechanic: isMechanic,
        onPost: () => context.push(AppRoutes.postNew),
        onTap: (t) {
          switch (t) {
            case RefixTab.feed:
              context.go(AppRoutes.home);
            case RefixTab.jobs:
              context.go(AppRoutes.jobs);
            case RefixTab.chats:
              context.go(AppRoutes.chats);
            case RefixTab.post:
              context.push(AppRoutes.postNew);
            case RefixTab.leaderboard:
              break;
            case RefixTab.profile:
              context.go(AppRoutes.profile);
          }
        },
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.top3, required this.meUid, required this.ref});
  final List<LeaderboardEntry> top3;
  final String? meUid;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    LeaderboardEntry? get(int i) => i < top3.length ? top3[i] : null;
    return SizedBox(
      height: 320,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: _PodiumColumn(
              entry: get(1),
              rank: 2,
              avatarSize: 72,
              avatarRingBg: _kRank2Avatar,
              plinthBg: _kRank2Plinth,
              plinthHeight: 112,
              badgeBg: _kCO2Color,
              isMe: get(1)?.uid == meUid,
            ),
          ),
          Expanded(
            child: _PodiumColumn(
              entry: get(0),
              rank: 1,
              avatarSize: 96,
              avatarRingBg: _kRank1Accent,
              plinthBg: const Color(0x33FD9670),
              plinthHeight: 152,
              badgeBg: _kRank1Accent,
              badgeTextColor: _kRank1Number,
              isLeader: true,
              isMe: get(0)?.uid == meUid,
            ),
          ),
          Expanded(
            child: _PodiumColumn(
              entry: get(2),
              rank: 3,
              avatarSize: 72,
              avatarRingBg: _kRank3Avatar,
              plinthBg: _kRank3Plinth,
              plinthHeight: 88,
              badgeBg: _kRow1Number,
              isMe: get(2)?.uid == meUid,
            ),
          ),
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({
    required this.entry,
    required this.rank,
    required this.avatarSize,
    required this.avatarRingBg,
    required this.plinthBg,
    required this.plinthHeight,
    required this.badgeBg,
    this.badgeTextColor = Colors.white,
    this.isLeader = false,
    this.isMe = false,
  });

  final LeaderboardEntry? entry;
  final int rank;
  final double avatarSize;
  final Color avatarRingBg;
  final Color plinthBg;
  final double plinthHeight;
  final Color badgeBg;
  final Color badgeTextColor;
  final bool isLeader;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final co2Label = e == null ? '—' : '${e.co2SavedKg.toStringAsFixed(0)} kg';
    final displayName = isMe ? 'You' : (e?.displayName ?? '—');
    final nameStyle = isLeader
        ? GoogleFonts.libreCaslonText(
            fontSize: 20,
            height: 24 / 20,
            color: _kListTextHeading,
          )
        : GoogleFonts.plusJakartaSans(
            fontSize: 14,
            height: 20 / 14,
            letterSpacing: 0.14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1C1C15),
          );
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (isLeader)
          const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Icon(
              Icons.emoji_events_rounded,
              color: _kRank1Accent,
              size: 20,
            ),
          ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: avatarSize,
              height: avatarSize,
              decoration: BoxDecoration(
                color: avatarRingBg,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _kPodiumAvatarRing,
                  width: isLeader ? 4 : 2,
                ),
              ),
              alignment: Alignment.center,
              child: Container(
                width: avatarSize - (isLeader ? 18 : 12),
                height: avatarSize - (isLeader ? 18 : 12),
                decoration: const BoxDecoration(
                  color: _kPodiumAvatarBg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.eco,
                  size: avatarSize * 0.45,
                  color: const Color(0xFF244535),
                ),
              ),
            ),
            Positioned(
              right: -4,
              bottom: -4,
              child: Container(
                width: isLeader ? 32 : 24,
                height: isLeader ? 32 : 24,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$rank',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: isLeader ? 14 : 12,
                    fontWeight: FontWeight.w700,
                    color: badgeTextColor,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: nameStyle,
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: plinthHeight,
          width: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: plinthBg,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0D032416),
                  offset: Offset(0, 4),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Center(
                child: Text(
                  co2Label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    height: 24 / 16,
                    fontWeight: isLeader ? FontWeight.w700 : FontWeight.w400,
                    color: _kCO2Color,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RankList extends StatelessWidget {
  const _RankList({
    required this.items,
    required this.meUid,
    required this.ref,
  });
  final List<LeaderboardEntry> items;
  final String? meUid;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ChatColors.cardBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            offset: Offset(0, 20),
            blurRadius: 25,
            spreadRadius: -5,
          ),
          BoxShadow(
            color: Color(0x1A000000),
            offset: Offset(0, 8),
            blurRadius: 10,
            spreadRadius: -6,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _RankRow(
                rank: i + 1,
                entry: items[i],
                highlighted: items[i].uid == meUid,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RankRow extends ConsumerWidget {
  const _RankRow({
    required this.rank,
    required this.entry,
    required this.highlighted,
  });
  final int rank;
  final LeaderboardEntry entry;
  final bool highlighted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileByUidProvider(entry.uid)).asData?.value;
    final avatar = kAvatarIcons.firstWhere(
      (a) => a.id == (profile?.avatarId ?? ''),
      orElse: () => kAvatarIcons.first,
    );
    final co2Label =
        '${entry.co2SavedKg.toStringAsFixed(entry.co2SavedKg >= 100 ? 0 : 1)} kg';
    final numberStyle = GoogleFonts.plusJakartaSans(
      fontSize: 16,
      height: 24 / 16,
      color: highlighted ? _kRank1Number : ChatColors.label,
    );
    final nameStyle = GoogleFonts.plusJakartaSans(
      fontSize: 16,
      height: 24 / 16,
      color: highlighted ? _kHighlightText : _kListTextHeading,
    );
    final co2Style = GoogleFonts.plusJakartaSans(
      fontSize: 16,
      height: 24 / 16,
      fontWeight: highlighted ? FontWeight.w700 : FontWeight.w400,
      color: highlighted ? _kHighlightText : _kCO2Color,
    );
    return Material(
      color: highlighted ? _kHighlightBg : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/profile/${entry.uid}'),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: highlighted
                ? const [
                    BoxShadow(
                      color: Color(0x0D000000),
                      offset: Offset(0, 1),
                      blurRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                SizedBox(width: 32, child: Text('$rank', style: numberStyle)),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _kPodiumAvatarBg,
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A000000),
                        offset: Offset(0, 10),
                        blurRadius: 15,
                        spreadRadius: -3,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    avatar.icon,
                    size: 22,
                    color: const Color(0xFF244535),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      style: nameStyle,
                      children: [
                        TextSpan(text: entry.displayName),
                        if (highlighted)
                          TextSpan(
                            text: ' — you',
                            style: nameStyle.copyWith(
                              color: nameStyle.color?.withValues(alpha: 0.7),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Text(co2Label, style: co2Style),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
