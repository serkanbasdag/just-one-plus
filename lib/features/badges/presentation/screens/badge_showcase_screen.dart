import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/models/badge_model.dart';
import '../../data/repositories/badge_repository.dart';
import '../widgets/badge_tile.dart';
import '../widgets/badge_detail_sheet.dart';

class BadgeShowcaseScreen extends ConsumerStatefulWidget {
  const BadgeShowcaseScreen({super.key});

  @override
  ConsumerState<BadgeShowcaseScreen> createState() => _BadgeShowcaseScreenState();
}

class _BadgeShowcaseScreenState extends ConsumerState<BadgeShowcaseScreen> {
  String _selectedCategory = 'Tümü';

  @override
  void initState() {
    super.initState();
    // Sayfa her açıldığında rozetleri yeniden çek (stale cache'i önle)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.invalidate(allBadgesProvider);
      ref.invalidate(userBadgesProvider);
    });
  }
  
  final List<String> _categories = [
    'Tümü',
    'Zaman',
    'Seri',
    'Milestone',
    'Lig',
    'Özel',
    'Sezon'
  ];

  @override
  Widget build(BuildContext context) {
    final allBadgesAsync = ref.watch(allBadgesProvider);
    final userBadgesAsync = ref.watch(userBadgesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        // ── Savunma amaçlı leading butonu ──
        // Deep-link/push notification ile açıldığında stack boş olabilir.
        // canPop true ise varsayılan geri butonunu göster,
        // false ise "Kapat" butonu ile ana sayfaya yönlendir.
        leading: Navigator.canPop(context)
            ? null // Varsayılan back button çalışır
            : IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => GoRouter.of(context).go('/member-home'),
              ),
        title: Text(
          'Rozetlerim',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(40),
          child: _buildCountIndicator(allBadgesAsync, userBadgesAsync),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),
          _buildFilterChips(),
          const SizedBox(height: 16),
          Expanded(
            child: _buildGrid(allBadgesAsync, userBadgesAsync),
          ),
        ],
      ),
    );
  }

  Widget _buildCountIndicator(
    AsyncValue<List<BadgeModel>> allBadgesAsync,
    AsyncValue<List<UserBadgeModel>> userBadgesAsync,
  ) {
    return allBadgesAsync.when(
      data: (allBadges) {
        return userBadgesAsync.when(
          data: (userBadges) {
            final earnedCount = userBadges.map((e) => e.badgeId).toSet().length;
            final totalCount = allBadges.length;
            
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surfaceHighest,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '$earnedCount / $totalCount Rozet',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: _categories.map((category) {
          final isSelected = _selectedCategory == category;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _selectedCategory = category),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? Colors.white : AppColors.border,
                  ),
                ),
                child: Text(
                  category,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? Colors.black : Colors.white,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildGrid(
    AsyncValue<List<BadgeModel>> allBadgesAsync,
    AsyncValue<List<UserBadgeModel>> userBadgesAsync,
  ) {
    if (allBadgesAsync.isLoading || userBadgesAsync.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (allBadgesAsync.hasError) {
      return Center(
        child: Text(
          'Bir hata oluştu.',
          style: GoogleFonts.inter(color: Colors.white),
        ),
      );
    }

    final allBadges = allBadgesAsync.value ?? [];
    final userBadges = userBadgesAsync.value ?? [];

    // Filter by category
    final filteredBadges = _selectedCategory == 'Tümü'
        ? allBadges
        : allBadges.where((b) {
            final catStr = _getCategoryString(b.category);
            return catStr == _selectedCategory;
          }).toList();

    if (filteredBadges.isEmpty) {
      return Center(
        child: Text(
          'Bu kategoride rozet bulunmuyor.',
          style: GoogleFonts.inter(color: AppColors.onBackgroundMuted),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.75,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: filteredBadges.length,
      itemBuilder: (context, index) {
        final badge = filteredBadges[index];
        
        // Find matching user badge (most recent if multiple)
        final userBadge = userBadges
            .where((ub) => ub.badgeId == badge.id)
            .toList();
            
        UserBadgeModel? latestUserBadge;
        if (userBadge.isNotEmpty) {
          userBadge.sort((a, b) {
            final aTime = a.earnedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = b.earnedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
          latestUserBadge = userBadge.first;
        }

        return BadgeTile(
          badge: badge,
          userBadge: latestUserBadge,
          onTap: () {
            BadgeDetailSheet.show(
              context,
              badge: badge,
              userBadge: latestUserBadge,
            );
          },
        );
      },
    );
  }

  String _getCategoryString(BadgeCategory category) {
    switch (category) {
      case BadgeCategory.time: return 'Zaman';
      case BadgeCategory.streak: return 'Seri';
      case BadgeCategory.milestone: return 'Milestone';
      case BadgeCategory.league: return 'Lig';
      case BadgeCategory.social: return 'Sosyal';
      case BadgeCategory.special: return 'Özel';
      case BadgeCategory.season: return 'Sezon';
    }
  }
}
