import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../models/catalog_models.dart';
import '../../models/recipe_models.dart';
import '../../providers/app_provider.dart';
import '../../widgets/larder_widgets.dart';

class CollectionRouteArgs {
  final CuisineItem? cuisine;
  final FoodCategoryItem? category;

  const CollectionRouteArgs({
    this.cuisine,
    this.category,
  }) : assert(cuisine != null || category != null);
}

class CollectionRecipesScreen extends StatefulWidget {
  final CollectionRouteArgs args;

  const CollectionRecipesScreen({
    super.key,
    required this.args,
  });

  @override
  State<CollectionRecipesScreen> createState() => _CollectionRecipesScreenState();
}

class _CollectionRecipesScreenState extends State<CollectionRecipesScreen> {
  final TextEditingController _filterController = TextEditingController();
  List<Recipe> _recipes = [];
  bool _isLoading = true;
  String? _error;
  String _query = '';
  int _sortMode = 0; // 0: All, 1: Quickest, 2: Pantry Match

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRecipes());
  }

  Future<void> _loadRecipes({bool forceRefresh = false}) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final provider = context.read<AppProvider>();
      final fetched = widget.args.cuisine != null
          ? await provider.fetchCuisineRecipes(
              widget.args.cuisine!,
              forceRefresh: forceRefresh,
            )
          : await provider.fetchCategoryRecipes(
              widget.args.category!,
              forceRefresh: forceRefresh,
            );
      if (!mounted) return;
      setState(() {
        _recipes = fetched;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  List<Recipe> _visibleRecipes(AppProvider provider) {
    final q = _query.trim().toLowerCase();
    final list = q.isEmpty
        ? List<Recipe>.from(_recipes)
        : _recipes.where((r) {
            return r.title.toLowerCase().contains(q) ||
                r.ingredients.any((i) => i.name.toLowerCase().contains(q));
          }).toList();

    if (_sortMode == 1) {
      list.sort((a, b) => a.prepMinutes.compareTo(b.prepMinutes));
    } else if (_sortMode == 2) {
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
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final cuisine = widget.args.cuisine;
    final category = widget.args.category;

    final title = cuisine != null ? loc.t(cuisine.l10nKey) : loc.t(category!.l10nKey);
    final icon = cuisine != null ? cuisine.icon : category!.icon;
    final accent = cuisine != null ? cuisine.accentColor : category!.accentColor;
    final tint = cuisine != null ? cuisine.tintColor : category!.tintColor;

    final visible = _visibleRecipes(provider);
    final cols = Responsive.recipeGridColumns(context);
    final gridInset = _gridHorizontalInset(context);

    return Scaffold(
      backgroundColor: LarderColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: accent,
          backgroundColor: LarderColors.surface,
          onRefresh: () => _loadRecipes(forceRefresh: true),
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
                      const SizedBox(height: 10),
                      // Top Bar
                      Row(
                        children: [
                          LarderCircleButton(
                            icon: Icons.arrow_back_rounded,
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                          Expanded(
                            child: Text(
                              title,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LarderTheme.serif(
                                size: Responsive.scaleFont(context, 21, tabletSize: 24),
                              ),
                            ),
                          ),
                          LarderCircleButton(
                            icon: Icons.refresh_rounded,
                            onTap: () => _loadRecipes(forceRefresh: true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Tinted Collection Banner
                      LarderFadeSlide(
                        delayMs: 30,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: tint,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: accent.withValues(alpha: 0.26),
                                      blurRadius: 12,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: Icon(icon, color: Colors.white, size: 26),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: LarderTheme.serif(
                                        size: 22,
                                        color: LarderColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _isLoading
                                          ? loc.t('loading_more')
                                          : loc.t('recipes_count', {
                                              'count': '${_recipes.length}',
                                            }),
                                      style: LarderTheme.sans(
                                        size: 12.5,
                                        weight: FontWeight.w600,
                                        color: accent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Inline Search & Sort Controls
                      LarderFadeSlide(
                        delayMs: 70,
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: LarderColors.surface,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: LarderColors.border),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 14),
                              const Icon(
                                Icons.search_rounded,
                                size: 19,
                                color: LarderColors.textMuted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _filterController,
                                  onChanged: (v) => setState(() => _query = v),
                                  style: LarderTheme.sans(size: 13.5),
                                  decoration: InputDecoration(
                                    hintText: loc.t('filter_in_collection'),
                                    hintStyle: LarderTheme.sans(
                                      size: 13,
                                      color: LarderColors.textMuted,
                                    ),
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    filled: false,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ),
                              if (_query.isNotEmpty)
                                IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: LarderColors.textSecondary,
                                  ),
                                  onPressed: () {
                                    _filterController.clear();
                                    setState(() => _query = '');
                                  },
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      LarderFadeSlide(
                        delayMs: 100,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: [
                              _sortChip(loc.t('sort_all'), 0, accent),
                              const SizedBox(width: 8),
                              _sortChip(loc.t('sort_quickest'), 1, accent),
                              const SizedBox(width: 8),
                              _sortChip(loc.t('pantry_match'), 2, accent),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),

              if (_isLoading)
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: gridInset),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 248,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (_, __) => ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: const LarderShimmer(),
                      ),
                      childCount: cols * 3,
                    ),
                  ),
                )
              else if (_error != null)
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
                            size: 38,
                            color: LarderColors.textMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: LarderTheme.sans(
                              color: LarderColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: 170,
                            child: LarderPrimaryButton(
                              label: loc.t('update'),
                              leadingIcon: Icons.refresh_rounded,
                              onPressed: () => _loadRecipes(forceRefresh: true),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (visible.isEmpty)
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
                      mainAxisExtent: 256,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final recipe = visible[index];
                        final match = provider.matchForRecipe(recipe);
                        return RepaintBoundary(
                          child: LarderFadeSlide(
                            delayMs: ((index % 6) * 45).clamp(0, 220),
                            child: _recipeCard(context, loc, recipe, match),
                          ),
                        );
                      },
                      childCount: visible.length,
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

  Widget _sortChip(String label, int index, Color accent) {
    final active = _sortMode == index;
    return LarderPressScale(
      onTap: () => setState(() => _sortMode = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: active ? accent : LarderColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? accent : LarderColors.border,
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

  Widget _recipeCard(
    BuildContext context,
    AppLocalizations loc,
    Recipe recipe,
    PantryMatchResult match,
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
              height: 132,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  LarderRecipeImage(
                    imageUrl: recipe.imageUrl,
                    localImagePath: recipe.localImagePath,
                    width: double.infinity,
                    height: 132,
                    borderRadius: BorderRadius.zero,
                  ),
                  if (match.matchedCount > 0)
                    PositionedDirectional(
                      top: 8,
                      start: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: LarderColors.surface.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${match.matchedCount}/${match.totalCount}',
                          style: LarderTheme.mono(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: LarderColors.sageDark,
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
}
