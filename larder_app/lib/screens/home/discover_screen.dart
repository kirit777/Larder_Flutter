import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../models/recipe_models.dart';
import '../../providers/app_provider.dart';
import '../../widgets/larder_widgets.dart';

class DiscoverScreen extends StatefulWidget {
  final void Function(int tabIndex) onSwitchTab;

  const DiscoverScreen({
    super.key,
    required this.onSwitchTab,
  });

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedFilter = 0; // 0: All, 1: Under 30 min, 2: Pantry Match

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formattedDate() {
    final now = DateTime.now();
    const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${weekdays[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
  }

  String _greeting(AppLocalizations loc, String fullName) {
    final cleaned = fullName.trim();
    final firstName = cleaned.isEmpty ? 'Chef' : cleaned.split(RegExp(r'\s+')).first;
    final hour = DateTime.now().hour;
    if (hour < 12) return loc.t('good_morning', {'name': firstName});
    if (hour < 17) return loc.t('good_afternoon', {'name': firstName});
    return loc.t('good_evening', {'name': firstName});
  }

  List<Recipe> _filteredRecipes(AppProvider provider) {
    final base = provider.displayedRecipes;
    if (_selectedFilter == 1) {
      return base.where((r) => r.prepMinutes <= 30).toList();
    }
    if (_selectedFilter == 2) {
      final sorted = List<Recipe>.from(base);
      sorted.sort((a, b) =>
          provider.matchForRecipe(b).ratio.compareTo(provider.matchForRecipe(a).ratio));
      return sorted;
    }
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final tonightsPick = provider.tonightsPick;
    final recipes = _filteredRecipes(provider);
    final gridRecipes = provider.searchQuery.trim().isEmpty && tonightsPick != null
        ? recipes.where((r) => r.id != tonightsPick.id).toList()
        : recipes;
    final cols = Responsive.recipeGridColumns(context);
    final isSearching = provider.searchQuery.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: LarderColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: LarderColors.terracotta,
          backgroundColor: LarderColors.surface,
          onRefresh: provider.refreshRecipes,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: ResponsiveContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 14),
                      // Header: Date + Greeting + Avatar
                      LarderFadeSlide(
                        delayMs: 20,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _formattedDate(),
                                    style: LarderTheme.sans(
                                      size: 12,
                                      weight: FontWeight.w500,
                                      color: LarderColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _greeting(loc, provider.profile.name),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: LarderTheme.serif(
                                      size: Responsive.isCompactPhone(context) ? 23 : 26,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            LarderCircleButton(
                              icon: Icons.add_rounded,
                              size: 40,
                              onTap: () =>
                                  Navigator.of(context).pushNamed('/new-recipe'),
                            ),
                            const SizedBox(width: 8),
                            LarderAvatar(
                              name: provider.profile.name,
                              avatarPath: provider.profile.avatarPath,
                              radius: 21,
                              onTap: () =>
                                  Navigator.of(context).pushNamed('/profile'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Search Field
                      LarderFadeSlide(
                        delayMs: 60,
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: LarderColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: LarderColors.border),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 14),
                              const Icon(
                                Icons.search_rounded,
                                size: 20,
                                color: LarderColors.textMuted,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: provider.updateSearchQuery,
                                  style: LarderTheme.sans(size: 14),
                                  decoration: InputDecoration(
                                    hintText: loc.t('search_hint'),
                                    hintStyle: LarderTheme.sans(
                                      size: 13.5,
                                      color: LarderColors.textMuted,
                                    ),
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                    filled: false,
                                  ),
                                ),
                              ),
                              if (provider.isSearching)
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 12),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: LarderColors.terracotta,
                                    ),
                                  ),
                                )
                              else if (isSearching)
                                IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: LarderColors.textSecondary,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    provider.updateSearchQuery('');
                                  },
                                )
                              else
                                IconButton(
                                  icon: const Icon(
                                    Icons.tune_rounded,
                                    size: 19,
                                    color: LarderColors.textSecondary,
                                  ),
                                  onPressed: () => setState(
                                    () => _selectedFilter = (_selectedFilter + 1) % 3,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),

                      if (!isSearching && tonightsPick != null) ...[
                        const SizedBox(height: 22),
                        LarderFadeSlide(
                          delayMs: 100,
                          child: _buildTonightsPickSection(
                            context,
                            loc,
                            provider,
                            tonightsPick,
                          ),
                        ),
                      ],

                      if (!isSearching) ...[
                        const SizedBox(height: 16),
                        LarderFadeSlide(
                          delayMs: 140,
                          child: _buildPantrySummaryCard(loc, provider),
                        ),
                      ],

                      const SizedBox(height: 16),
                      // Filter Pills Row
                      LarderFadeSlide(
                        delayMs: 170,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: [
                              _filterChip(loc.t('all_recipes'), 0),
                              const SizedBox(width: 8),
                              _filterChip(loc.t('under_30'), 1),
                              const SizedBox(width: 8),
                              _filterChip(loc.t('pantry_match'), 2),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),

              // Loading / Error / Empty / Responsive Recipe Grid
              if (provider.isLoadingRecipes && provider.allRecipes.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: LarderColors.terracotta),
                  ),
                )
              else if (provider.recipeError != null && provider.allRecipes.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            size: 40,
                            color: LarderColors.textMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            provider.recipeError!,
                            textAlign: TextAlign.center,
                            style: LarderTheme.sans(
                              size: 14,
                              color: LarderColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: 180,
                            child: LarderPrimaryButton(
                              label: loc.t('update'),
                              leadingIcon: Icons.refresh_rounded,
                              onPressed: provider.refreshRecipes,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (gridRecipes.isEmpty && tonightsPick == null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        loc.t('no_results'),
                        textAlign: TextAlign.center,
                        style: LarderTheme.sans(
                          size: 14,
                          color: LarderColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverToBoxAdapter(
                  child: ResponsiveContainer(
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: isSearching
                          ? gridRecipes.length
                          : gridRecipes.length + 1,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 230,
                      ),
                      itemBuilder: (context, index) {
                        final planSlot = gridRecipes.length >= 3 ? 3 : gridRecipes.length;
                        final delay = ((index % 6) * 55).clamp(0, 280);
                        if (!isSearching && index == planSlot) {
                          return LarderFadeSlide(
                            delayMs: delay,
                            child: _buildWeeklyMealPlanCard(loc, provider),
                          );
                        }
                        final recipeIndex =
                            (!isSearching && index > planSlot) ? index - 1 : index;
                        final recipe = gridRecipes[recipeIndex];
                        return LarderFadeSlide(
                          delayMs: delay,
                          child: _buildGridRecipeCard(context, loc, recipe),
                        );
                      },
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTonightsPickSection(
    BuildContext context,
    AppLocalizations loc,
    AppProvider provider,
    Recipe pick,
  ) {
    final match = provider.matchForRecipe(pick);
    final isTablet = Responsive.isTablet(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              loc.t('tonights_pick'),
              style: LarderTheme.serif(size: 19, weight: FontWeight.w700),
            ),
            Text(
              loc.t('pantry_match_count', {
                'have': '${match.matchedCount}',
                'total': '${match.totalCount}',
              }),
              style: LarderTheme.sans(
                size: 12,
                weight: FontWeight.w600,
                color: LarderColors.sageDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LarderPressScale(
          onTap: () => Navigator.of(context).pushNamed(
            '/recipe-detail',
            arguments: pick,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: LarderColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: LarderColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    Hero(
                      tag: 'recipe_img_${pick.id}',
                      child: LarderRecipeImage(
                        imageUrl: pick.imageUrl,
                        localImagePath: pick.localImagePath,
                        width: double.infinity,
                        height: isTablet ? 240 : 186,
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                    PositionedDirectional(
                      top: 12,
                      start: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: LarderColors.surface.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: LarderColors.sageDark,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              pick.area.isNotEmpty ? pick.area : loc.t('ready_to_cook'),
                              style: LarderTheme.sans(
                                size: 11.5,
                                weight: FontWeight.w600,
                                color: LarderColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pick.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: LarderTheme.serif(
                                size: 19,
                                weight: FontWeight.w700,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${pick.prepMinutes} ${loc.t('min_short')} · ${pick.difficulty} · ${pick.calories} ${loc.t('kcal')}',
                              style: LarderTheme.sans(
                                size: 12,
                                color: LarderColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      LarderPressScale(
                        onTap: () => Navigator.of(context).pushNamed(
                          '/guided-cooking',
                          arguments: pick,
                        ),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: const BoxDecoration(
                            color: LarderColors.terracotta,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPantrySummaryCard(AppLocalizations loc, AppProvider provider) {
    final hasItems = provider.pantryItems.isNotEmpty;
    final preview = provider.pantryItems.take(3).map((e) => e.toLowerCase()).join(', ');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: LarderColors.surfaceWarm,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LarderColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.t('your_pantry_items', {'count': '${provider.pantryItems.length}'}),
                  style: LarderTheme.sans(
                    size: 14,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  hasItems
                      ? '${provider.readyToCookCount} ${loc.t('ready_to_cook').toLowerCase()} · $preview'
                      : loc.t('add_ingredient_hint'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: LarderTheme.sans(
                    size: 12,
                    color: LarderColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          LarderPressScale(
            onTap: () => widget.onSwitchTab(1),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: LarderColors.sage,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                hasItems ? loc.t('update') : loc.t('add'),
                style: LarderTheme.sans(
                  size: 12,
                  weight: FontWeight.w700,
                  color: LarderColors.sageDark,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, int index) {
    final active = _selectedFilter == index;
    return LarderPressScale(
      onTap: () => setState(() => _selectedFilter = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: active ? LarderColors.terracotta : LarderColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? LarderColors.terracotta : LarderColors.border,
          ),
        ),
        child: Text(
          label,
          style: LarderTheme.sans(
            size: 12.5,
            weight: FontWeight.w600,
            color: active ? Colors.white : LarderColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildGridRecipeCard(
    BuildContext context,
    AppLocalizations loc,
    Recipe recipe,
  ) {
    return LarderPressScale(
      onTap: () => Navigator.of(context).pushNamed(
        '/recipe-detail',
        arguments: recipe,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: LarderColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: LarderColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 128,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'recipe_img_${recipe.id}',
                    child: LarderRecipeImage(
                      imageUrl: recipe.imageUrl,
                      localImagePath: recipe.localImagePath,
                      width: double.infinity,
                      height: 128,
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  if (recipe.isUserCreated)
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: LarderColors.terracotta,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'My Kitchen',
                          style: LarderTheme.sans(
                            size: 10,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      recipe.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: LarderTheme.serif(
                        size: 15,
                        weight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    Text(
                      '${recipe.prepMinutes} ${loc.t('min_short')} · ${recipe.difficulty}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LarderTheme.sans(
                        size: 11.5,
                        color: LarderColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyMealPlanCard(AppLocalizations loc, AppProvider provider) {
    final nextEntry = provider.mealPlans.isNotEmpty ? provider.mealPlans.first : null;
    final nextRecipe =
        nextEntry != null ? provider.findRecipeById(nextEntry.recipeId) : null;

    return LarderPressScale(
      onTap: () => widget.onSwitchTab(2),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: LarderColors.surfaceWarm,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: LarderColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: LarderColors.terracottaSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.calendar_today_rounded,
                    size: 17,
                    color: LarderColors.terracotta,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: LarderColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: LarderColors.border),
                  ),
                  child: Text(
                    loc.t('left', {'count': '${provider.mealPlans.length}'}),
                    style: LarderTheme.mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: LarderColors.terracotta,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              loc.t('weekly_meal_plan'),
              style: LarderTheme.serif(
                size: 17,
                weight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              nextRecipe != null
                  ? '${nextEntry!.mealType} · ${nextRecipe.title}'
                  : loc.t('add_to_plan'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: LarderTheme.sans(
                size: 12,
                color: LarderColors.textSecondary,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
