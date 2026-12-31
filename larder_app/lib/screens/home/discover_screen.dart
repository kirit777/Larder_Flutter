import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../models/catalog_models.dart';
import '../../models/recipe_models.dart';
import '../../providers/app_provider.dart';
import '../../widgets/larder_widgets.dart';
import 'collection_recipes_screen.dart';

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
  final ScrollController _scrollController = ScrollController();

  int _selectedFilter = 0; // 0: All, 1: Under 30 min, 2: Pantry Match
  String? _difficultyFilter; // null | Easy | Medium | Chef
  int? _maxPrepMinutes; // null | 15 | 30 | 45
  String? _cuisineAreaFilter; // null or CuisineItem.mealDbArea
  bool _isPickingSurprise = false;

  bool get _hasAdvancedFilters =>
      _difficultyFilter != null ||
      _maxPrepMinutes != null ||
      _cuisineAreaFilter != null;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 380) {
      context.read<AppProvider>().loadMoreRecipes();
    }
  }

  Future<void> _openSurpriseDish() async {
    if (_isPickingSurprise) return;
    setState(() => _isPickingSurprise = true);
    try {
      final recipe = await context.read<AppProvider>().fetchSurpriseRecipe();
      if (!mounted) return;
      if (recipe != null) {
        Navigator.of(context).pushNamed('/recipe-detail', arguments: recipe);
      }
    } finally {
      if (mounted) setState(() => _isPickingSurprise = false);
    }
  }

  void _openFilterPopup(BuildContext context, AppLocalizations loc) {
    int tempQuick = _selectedFilter;
    String? tempDifficulty = _difficultyFilter;
    int? tempMaxMins = _maxPrepMinutes;
    String? tempCuisine = _cuisineAreaFilter;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: LarderColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Center(
                heightFactor: 1.0,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: LarderColors.border,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              loc.t('filter_recipes'),
                              style: LarderTheme.serif(size: 22),
                            ),
                            TextButton(
                              onPressed: () => setModalState(() {
                                tempQuick = 0;
                                tempDifficulty = null;
                                tempMaxMins = null;
                                tempCuisine = null;
                              }),
                              child: Text(
                                loc.t('reset'),
                                style: LarderTheme.sans(
                                  size: 13,
                                  weight: FontWeight.w700,
                                  color: LarderColors.terracotta,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Quick Mode
                        Text(
                          loc.t('all_recipes'),
                          style: LarderTheme.sans(
                            size: 12.5,
                            weight: FontWeight.w700,
                            color: LarderColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _popupChip(loc.t('all_recipes'), tempQuick == 0, () {
                              setModalState(() => tempQuick = 0);
                            }),
                            _popupChip(loc.t('under_30'), tempQuick == 1, () {
                              setModalState(() => tempQuick = 1);
                            }),
                            _popupChip(loc.t('pantry_match'), tempQuick == 2, () {
                              setModalState(() => tempQuick = 2);
                            }),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Max Prep Time
                        Text(
                          loc.t('total_time'),
                          style: LarderTheme.sans(
                            size: 12.5,
                            weight: FontWeight.w700,
                            color: LarderColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _popupChip(loc.t('sort_all'), tempMaxMins == null, () {
                              setModalState(() => tempMaxMins = null);
                            }),
                            for (final mins in [15, 30, 45])
                              _popupChip(
                                '≤ $mins ${loc.t('min_short')}',
                                tempMaxMins == mins,
                                () => setModalState(() => tempMaxMins = mins),
                              ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Difficulty
                        Text(
                          loc.t('skill'),
                          style: LarderTheme.sans(
                            size: 12.5,
                            weight: FontWeight.w700,
                            color: LarderColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _popupChip(loc.t('sort_all'), tempDifficulty == null, () {
                              setModalState(() => tempDifficulty = null);
                            }),
                            for (final diff in ['Easy', 'Medium', 'Chef'])
                              _popupChip(
                                diff,
                                tempDifficulty == diff,
                                () => setModalState(() => tempDifficulty = diff),
                              ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Cuisine
                        Text(
                          loc.t('explore_cuisines'),
                          style: LarderTheme.sans(
                            size: 12.5,
                            weight: FontWeight.w700,
                            color: LarderColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _popupChip(loc.t('sort_all'), tempCuisine == null, () {
                              setModalState(() => tempCuisine = null);
                            }),
                            for (final c in LarderCatalog.cuisines.take(8))
                              _popupChip(
                                loc.t(c.l10nKey),
                                tempCuisine == c.mealDbArea,
                                () => setModalState(
                                  () => tempCuisine =
                                      tempCuisine == c.mealDbArea ? null : c.mealDbArea,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 22),

                        LarderPrimaryButton(
                          label: loc.t('apply_filters'),
                          trailingIcon: Icons.check_rounded,
                          onPressed: () {
                            setState(() {
                              _selectedFilter = tempQuick;
                              _difficultyFilter = tempDifficulty;
                              _maxPrepMinutes = tempMaxMins;
                              _cuisineAreaFilter = tempCuisine;
                            });
                            Navigator.of(ctx).pop();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _popupChip(String label, bool selected, VoidCallback onTap) {
    return LarderPressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? LarderColors.terracotta : LarderColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? LarderColors.terracotta : LarderColors.border,
          ),
        ),
        child: Text(
          label,
          style: LarderTheme.sans(
            size: 12.5,
            weight: FontWeight.w600,
            color: selected ? Colors.white : LarderColors.textPrimary,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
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
    var list = List<Recipe>.from(provider.displayedRecipes);

    if (_selectedFilter == 1) {
      list = list.where((r) => r.prepMinutes <= 30).toList();
    }
    if (_maxPrepMinutes != null) {
      list = list.where((r) => r.prepMinutes <= _maxPrepMinutes!).toList();
    }
    if (_difficultyFilter != null) {
      list = list
          .where((r) => r.difficulty.toLowerCase() == _difficultyFilter!.toLowerCase())
          .toList();
    }
    if (_cuisineAreaFilter != null) {
      final target = _cuisineAreaFilter!.toLowerCase();
      list = list
          .where((r) =>
              r.area.toLowerCase() == target ||
              r.tags.any((t) => t.toLowerCase() == target))
          .toList();
    }
    if (_selectedFilter == 2) {
      list.sort((a, b) =>
          provider.matchForRecipe(b).ratio.compareTo(provider.matchForRecipe(a).ratio));
    }
    return list;
  }

  double _gridHorizontalInset(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final maxW = Responsive.maxContentWidth(context);
    final basePad = Responsive.horizontalPadding(context);
    if (maxW.isFinite && screenW > maxW) {
      return ((screenW - maxW) / 2) + basePad;
    }
    return basePad;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final tonightsPick = provider.tonightsPick;
    final recipes = _filteredRecipes(provider);
    final isSearching = provider.searchQuery.trim().isNotEmpty || _hasAdvancedFilters;
    final gridRecipes = !isSearching && tonightsPick != null
        ? recipes.where((r) => r.id != tonightsPick.id).toList()
        : recipes;
    final cols = Responsive.recipeGridColumns(context);
    final gridInset = _gridHorizontalInset(context);
    final planSlot = gridRecipes.length >= 3 ? 3 : gridRecipes.length;

    return Scaffold(
      backgroundColor: LarderColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: LarderColors.terracotta,
          backgroundColor: LarderColors.surface,
          onRefresh: provider.refreshRecipes,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              // 1. Header & Search Bar
              SliverToBoxAdapter(
                child: ResponsiveContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 14),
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

                      // Search Bar with Filter Popup Button
                      LarderFadeSlide(
                        delayMs: 50,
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
                                  padding: EdgeInsets.symmetric(horizontal: 10),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: LarderColors.terracotta,
                                    ),
                                  ),
                                )
                              else if (provider.searchQuery.trim().isNotEmpty)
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
                                ),
                              // Filter Popup Icon Button (always accessible)
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      Icons.tune_rounded,
                                      size: 20,
                                      color: _hasAdvancedFilters
                                          ? LarderColors.terracotta
                                          : LarderColors.textSecondary,
                                    ),
                                    onPressed: () => _openFilterPopup(context, loc),
                                  ),
                                  if (_hasAdvancedFilters)
                                    PositionedDirectional(
                                      top: 10,
                                      end: 10,
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: LarderColors.terracotta,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. Full-Bleed Horizontal Sliders (No left/right edge clipping!)
              if (!isSearching) ...[
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: gridInset),
                        child: Text(
                          loc.t('cravings_categories'),
                          style: LarderTheme.serif(size: 19, weight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 112,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.none,
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.symmetric(horizontal: gridInset),
                          itemCount: LarderCatalog.categories.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final cat = LarderCatalog.categories[index];
                            return LarderPressScale(
                              onTap: () => Navigator.of(context).pushNamed(
                                '/collection',
                                arguments: CollectionRouteArgs(category: cat),
                              ),
                              child: Container(
                                width: 106,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: LarderColors.surface,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: LarderColors.border),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: cat.tintColor,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        cat.icon,
                                        size: 21,
                                        color: cat.accentColor,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      loc.t(cat.l10nKey),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: LarderTheme.sans(
                                        size: 11.5,
                                        weight: FontWeight.w700,
                                        height: 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),

                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: gridInset),
                        child: Text(
                          loc.t('explore_cuisines'),
                          style: LarderTheme.serif(size: 19, weight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 46,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.none,
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.symmetric(horizontal: gridInset),
                          itemCount: LarderCatalog.cuisines.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final cuisine = LarderCatalog.cuisines[index];
                            return LarderPressScale(
                              onTap: () => Navigator.of(context).pushNamed(
                                '/collection',
                                arguments: CollectionRouteArgs(cuisine: cuisine),
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: cuisine.tintColor,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: cuisine.accentColor.withValues(alpha: 0.22),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      cuisine.icon,
                                      size: 16,
                                      color: cuisine.accentColor,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      loc.t(cuisine.l10nKey),
                                      style: LarderTheme.sans(
                                        size: 12.5,
                                        weight: FontWeight.w700,
                                        color: cuisine.accentColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. Tonight's Pick, Surprise Me & Pantry Summary
                SliverToBoxAdapter(
                  child: ResponsiveContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (tonightsPick != null) ...[
                          const SizedBox(height: 22),
                          LarderFadeSlide(
                            delayMs: 110,
                            child: _buildTonightsPickSection(
                              context,
                              loc,
                              provider,
                              tonightsPick,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        LarderFadeSlide(
                          delayMs: 135,
                          child: _buildSurpriseMeCard(loc),
                        ),
                        const SizedBox(height: 14),
                        LarderFadeSlide(
                          delayMs: 150,
                          child: _buildPantrySummaryCard(loc, provider),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              // 4. Full-Bleed Filter Pills Row
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 18, bottom: 16),
                  child: SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.symmetric(horizontal: gridInset),
                      children: [
                        _filterChip(loc.t('all_recipes'), 0),
                        const SizedBox(width: 8),
                        _filterChip(loc.t('under_30'), 1),
                        const SizedBox(width: 8),
                        _filterChip(loc.t('pantry_match'), 2),
                        if (_hasAdvancedFilters) ...[
                          const SizedBox(width: 8),
                          LarderPressScale(
                            onTap: () => setState(() {
                              _difficultyFilter = null;
                              _maxPrepMinutes = null;
                              _cuisineAreaFilter = null;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: LarderColors.terracottaSoft,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    loc.t('clear'),
                                    style: LarderTheme.sans(
                                      size: 12,
                                      weight: FontWeight.w700,
                                      color: LarderColors.terracotta,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.close_rounded,
                                    size: 14,
                                    color: LarderColors.terracotta,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // 5. Loading / Error / Empty / Tight Lazy Recipe Grid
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
              else if (gridRecipes.isEmpty)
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
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: gridInset),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 226,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        if (!isSearching && index == planSlot) {
                          return RepaintBoundary(
                            child: _buildWeeklyMealPlanCard(loc, provider),
                          );
                        }
                        final recipeIndex =
                            (!isSearching && index > planSlot) ? index - 1 : index;
                        final recipe = gridRecipes[recipeIndex];
                        return RepaintBoundary(
                          child: _buildGridRecipeCard(context, loc, recipe),
                        );
                      },
                      childCount: isSearching
                          ? gridRecipes.length
                          : gridRecipes.length + 1,
                    ),
                  ),
                ),

              // Bottom pagination loader
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: provider.isLoadingMore
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: LarderColors.terracotta,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              loc.t('loading_more'),
                              style: LarderTheme.sans(
                                size: 12.5,
                                color: LarderColors.textSecondary,
                              ),
                            ),
                          ],
                        )
                      : const SizedBox(height: 8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSurpriseMeCard(AppLocalizations loc) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: LarderColors.terracottaSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LarderColors.terracotta.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: LarderColors.terracotta,
              shape: BoxShape.circle,
            ),
            child: _isPickingSurprise
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(
                    Icons.auto_awesome_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.t('surprise_me'),
                  style: LarderTheme.sans(
                    size: 14,
                    weight: FontWeight.w700,
                    color: LarderColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  loc.t('surprise_sub'),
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
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 124),
            child: LarderPressScale(
              onTap: _isPickingSurprise ? null : _openSurpriseDish,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: LarderColors.terracotta,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _isPickingSurprise ? loc.t('finding_dish') : loc.t('pick_dish'),
                    maxLines: 1,
                    style: LarderTheme.sans(
                      size: 12,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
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
            Expanded(
              child: Text(
                loc.t('tonights_pick'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LarderTheme.serif(size: 19, weight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                loc.t('pantry_match_count', {
                  'have': '${match.matchedCount}',
                  'total': '${match.totalCount}',
                }),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: LarderTheme.sans(
                  size: 12,
                  weight: FontWeight.w600,
                  color: LarderColors.sageDark,
                ),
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
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 116),
            child: LarderPressScale(
              onTap: () => widget.onSwitchTab(1),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                decoration: BoxDecoration(
                  color: LarderColors.sage,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    hasItems ? loc.t('update') : loc.t('add'),
                    maxLines: 1,
                    style: LarderTheme.sans(
                      size: 12,
                      weight: FontWeight.w700,
                      color: LarderColors.sageDark,
                    ),
                  ),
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

  /// Tight, balanced recipe card with zero awkward gap between title & bottom metadata.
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
              height: 140,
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
                      height: 140,
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  if (recipe.area.isNotEmpty)
                    PositionedDirectional(
                      top: 8,
                      start: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: LarderColors.surface.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          recipe.isUserCreated ? 'My Kitchen' : recipe.area,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LarderTheme.sans(
                            size: 10,
                            weight: FontWeight.w700,
                            color: recipe.isUserCreated
                                ? LarderColors.terracotta
                                : LarderColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      recipe.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: LarderTheme.serif(
                        size: 14.5,
                        weight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 12,
                          color: LarderColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${recipe.prepMinutes} ${loc.t('min_short')} · ${recipe.difficulty}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LarderTheme.sans(
                              size: 11.5,
                              color: LarderColors.textSecondary,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ],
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
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: LarderColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: LarderColors.border),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        loc.t('left', {'count': '${provider.mealPlans.length}'}),
                        maxLines: 1,
                        style: LarderTheme.mono(
                          size: 10,
                          weight: FontWeight.w700,
                          color: LarderColors.terracotta,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              loc.t('weekly_meal_plan'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: LarderTheme.serif(
                size: 16.5,
                weight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              nextRecipe != null
                  ? '${nextEntry!.mealType} · ${nextRecipe.title}'
                  : loc.t('add_to_plan'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: LarderTheme.sans(
                size: 12,
                color: LarderColors.textSecondary,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
