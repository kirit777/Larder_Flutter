import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../models/recipe_models.dart';
import '../../providers/app_provider.dart';
import '../../widgets/larder_widgets.dart';

class PantryScreen extends StatefulWidget {
  final void Function(int tabIndex) onSwitchTab;

  const PantryScreen({
    super.key,
    required this.onSwitchTab,
  });

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  final TextEditingController _inputController = TextEditingController();

  void _handleAdd(AppProvider provider) {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    provider.addPantryItem(text);
    _inputController.clear();
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final sortedRecipes = provider.recipesSortedByPantryMatch;
    final isTablet = Responsive.isTablet(context);

    return Scaffold(
      backgroundColor: LarderColors.background,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: ResponsiveContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                loc.t('ingredients_stocked', {
                                  'count': '${provider.pantryItems.length}',
                                }),
                                style: LarderTheme.sans(
                                  size: 12,
                                  color: LarderColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                loc.t('your_pantry'),
                                style: LarderTheme.serif(size: 27),
                              ),
                            ],
                          ),
                        ),
                        LarderAvatar(
                          name: provider.profile.name,
                          avatarPath: provider.profile.avatarPath,
                          radius: 21,
                          onTap: () => Navigator.of(context).pushNamed('/profile'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Add ingredient bar
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: LarderColors.surface,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: LarderColors.border),
                            ),
                            child: Row(
                              children: [
                                const SizedBox(width: 14),
                                const Icon(
                                  Icons.add_circle_outline_rounded,
                                  size: 19,
                                  color: LarderColors.textMuted,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _inputController,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) => _handleAdd(provider),
                                    style: LarderTheme.sans(size: 13.5),
                                    decoration: InputDecoration(
                                      hintText: loc.t('add_ingredient_hint'),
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
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 118),
                          child: LarderPressScale(
                            onTap: () => _handleAdd(provider),
                            child: Container(
                              height: 48,
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              decoration: BoxDecoration(
                                color: LarderColors.terracotta,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              alignment: Alignment.center,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  loc.t('add'),
                                  maxLines: 1,
                                  style: LarderTheme.sans(
                                    size: 13.5,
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
                    const SizedBox(height: 22),

                    // In your kitchen right now
                    Text(
                      loc.t('in_kitchen_now'),
                      style: LarderTheme.sans(
                        size: 13.5,
                        weight: FontWeight.w700,
                        color: LarderColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (provider.pantryItems.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: LarderColors.surfaceWarm,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: LarderColors.border),
                        ),
                        child: Text(
                          loc.t('add_ingredient_hint'),
                          style: LarderTheme.sans(
                            size: 13,
                            color: LarderColors.textSecondary,
                          ),
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: provider.pantryItems.map((item) {
                          return AnimatedSize(
                            duration: const Duration(milliseconds: 200),
                            child: Container(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                13,
                                7,
                                8,
                                7,
                              ),
                              decoration: BoxDecoration(
                                color: LarderColors.sage,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    item,
                                    style: LarderTheme.sans(
                                      size: 12.5,
                                      weight: FontWeight.w600,
                                      color: LarderColors.sageDark,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  GestureDetector(
                                    onTap: () => provider.removePantryItem(item),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 15,
                                      color: LarderColors.sageDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 26),

                    // Ready to cook header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            loc.t('ready_to_cook'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LarderTheme.serif(size: 21),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            loc.t('sorted_by_match'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: LarderTheme.sans(
                              size: 12,
                              color: LarderColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),

            if (sortedRecipes.isEmpty)
              SliverToBoxAdapter(
                child: ResponsiveContainer(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      loc.t('no_results'),
                      textAlign: TextAlign.center,
                      style: LarderTheme.sans(color: LarderColors.textSecondary),
                    ),
                  ),
                ),
              )
            else
              SliverToBoxAdapter(
                child: ResponsiveContainer(
                  child: isTablet
                      ? GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: sortedRecipes.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 10,
                            mainAxisExtent: 94,
                          ),
                          itemBuilder: (context, index) => LarderFadeSlide(
                            delayMs: ((index % 6) * 50).clamp(0, 250),
                            child: _pantryRecipeTile(
                              context,
                              loc,
                              provider,
                              sortedRecipes[index],
                            ),
                          ),
                        )
                      : Column(
                          children: sortedRecipes
                              .map(
                                (r) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _pantryRecipeTile(context, loc, provider, r),
                                ),
                              )
                              .toList(),
                        ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ),
      ),
    );
  }

  Widget _pantryRecipeTile(
    BuildContext context,
    AppLocalizations loc,
    AppProvider provider,
    Recipe recipe,
  ) {
    final match = provider.matchForRecipe(recipe);
    final isReady = match.missingIngredients.isEmpty;
    final subtitle = isReady
        ? '${loc.t('of_ingredients', {
            'have': '${match.matchedCount}',
            'total': '${match.totalCount}',
          })} · ${recipe.prepMinutes} ${loc.t('min_short')}'
        : '${loc.t('missing_ing', {
            'item': match.missingIngredients.first.toLowerCase(),
          })} · ${recipe.prepMinutes} ${loc.t('min_short')}';

    return LarderPressScale(
      onTap: () => Navigator.of(context).pushNamed(
        '/recipe-detail',
        arguments: recipe,
      ),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: LarderColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: LarderColors.border),
        ),
        child: Row(
          children: [
            LarderRecipeImage(
              imageUrl: recipe.imageUrl,
              localImagePath: recipe.localImagePath,
              width: 62,
              height: 62,
              borderRadius: BorderRadius.circular(13),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    recipe.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LarderTheme.sans(
                      size: 14,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LarderTheme.sans(
                      size: 12,
                      weight: isReady ? FontWeight.w600 : FontWeight.w500,
                      color: isReady
                          ? LarderColors.sageDark
                          : LarderColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: LarderColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
