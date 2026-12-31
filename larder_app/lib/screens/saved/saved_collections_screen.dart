import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../models/recipe_models.dart';
import '../../providers/app_provider.dart';
import '../../widgets/larder_widgets.dart';

class SavedCollectionsScreen extends StatelessWidget {
  final void Function(int tabIndex) onSwitchTab;

  const SavedCollectionsScreen({
    super.key,
    required this.onSwitchTab,
  });

  void _showCreateCookbookDialog(
    BuildContext context,
    AppProvider provider,
    AppLocalizations loc,
  ) {
    final controller = TextEditingController();
    bool isPrivate = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: LarderColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(loc.t('cookbooks'), style: LarderTheme.serif(size: 22)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'e.g. Weeknight Favorites',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isPrivate ? loc.t('private') : loc.t('shared'),
                    style: LarderTheme.sans(size: 13.5, weight: FontWeight.w600),
                  ),
                  Switch.adaptive(
                    value: !isPrivate,
                    activeTrackColor: LarderColors.sageDark,
                    onChanged: (v) => setDialogState(() => isPrivate = !v),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                loc.t('previous'),
                style: LarderTheme.sans(color: LarderColors.textSecondary),
              ),
            ),
            TextButton(
              onPressed: () async {
                if (controller.text.trim().isNotEmpty) {
                  await provider.createCookbook(
                    controller.text.trim(),
                    isPrivate: isPrivate,
                  );
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(
                loc.t('add'),
                style: LarderTheme.sans(
                  weight: FontWeight.w700,
                  color: LarderColors.terracotta,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openCookbookSheet(
    BuildContext context,
    AppProvider provider,
    AppLocalizations loc,
    Cookbook book,
  ) {
    final futureRecipes = provider.resolveRecipesForIds(book.recipeIds);

    showModalBottomSheet(
      context: context,
      backgroundColor: LarderColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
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
                  Expanded(
                    child: Text(book.title, style: LarderTheme.serif(size: 23)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: book.isPrivate
                          ? LarderColors.surfaceWarm
                          : LarderColors.sage,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      book.isPrivate ? loc.t('private') : loc.t('shared'),
                      style: LarderTheme.sans(
                        size: 11.5,
                        weight: FontWeight.w700,
                        color: book.isPrivate
                            ? LarderColors.textSecondary
                            : LarderColors.sageDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FutureBuilder<List<Recipe>>(
                future: futureRecipes,
                initialData: book.recipeIds
                    .map(provider.findRecipeById)
                    .whereType<Recipe>()
                    .toList(),
                builder: (_, snap) {
                  final recipes = snap.data ?? const [];
                  if (snap.connectionState == ConnectionState.waiting &&
                      recipes.isEmpty &&
                      book.recipeIds.isNotEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: LarderColors.terracotta,
                        ),
                      ),
                    );
                  }
                  if (recipes.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        loc.t('no_results'),
                        style: LarderTheme.sans(color: LarderColors.textSecondary),
                      ),
                    );
                  }
                  return ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 340),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: recipes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final r = recipes[i];
                      return LarderPressScale(
                        onTap: () {
                          Navigator.of(ctx).pop();
                          Navigator.of(context).pushNamed(
                            '/recipe-detail',
                            arguments: r,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: LarderColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: LarderColors.border),
                          ),
                          child: Row(
                            children: [
                              LarderRecipeImage(
                                imageUrl: r.imageUrl,
                                localImagePath: r.localImagePath,
                                width: 54,
                                height: 54,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: LarderTheme.sans(
                                        size: 14,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${r.prepMinutes} ${loc.t('min_short')} · ${r.difficulty}',
                                      style: LarderTheme.sans(
                                        size: 12,
                                        color: LarderColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: LarderColors.textMuted,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final cookbooks = provider.cookbooks;
    final saved = provider.savedRecipes;
    final sharedCount = cookbooks.where((c) => !c.isPrivate).length;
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
                                loc.t('cookbooks_summary', {
                                  'books': '${cookbooks.length}',
                                  'recipes': '${saved.length}',
                                }),
                                style: LarderTheme.sans(
                                  size: 12,
                                  color: LarderColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                loc.t('saved_collections'),
                                style: LarderTheme.serif(size: 27),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            LarderCircleButton(
                              icon: Icons.add_rounded,
                              size: 40,
                              onTap: () =>
                                  _showCreateCookbookDialog(context, provider, loc),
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
                      ],
                    ),
                    const SizedBox(height: 22),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            loc.t('cookbooks'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LarderTheme.serif(size: 20),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            '$sharedCount ${loc.t('shared').toLowerCase()}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: LarderTheme.sans(
                              size: 12,
                              weight: FontWeight.w600,
                              color: LarderColors.terracotta,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (cookbooks.isEmpty)
                      LarderPressScale(
                        onTap: () =>
                            _showCreateCookbookDialog(context, provider, loc),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: LarderColors.surfaceWarm,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: LarderColors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: LarderColors.terracottaSoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.add_rounded,
                                  color: LarderColors.terracotta,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      loc.t('cookbooks'),
                                      style: LarderTheme.serif(size: 17),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      loc.t('add'),
                                      style: LarderTheme.sans(
                                        size: 12.5,
                                        color: LarderColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: cookbooks.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: isTablet ? 3 : 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 222,
                        ),
                        itemBuilder: (context, index) {
                          final book = cookbooks[index];
                          final coverRecipe = book.recipeIds.isNotEmpty
                              ? provider.findRecipeById(book.recipeIds.first)
                              : null;
                          return LarderPressScale(
                            onTap: () =>
                                _openCookbookSheet(context, provider, loc, book),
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
                                  LarderRecipeImage(
                                    imageUrl: coverRecipe?.imageUrl ?? '',
                                    localImagePath: coverRecipe?.localImagePath,
                                    width: double.infinity,
                                    height: 112,
                                    borderRadius: BorderRadius.zero,
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(11),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            book.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: LarderTheme.serif(
                                              size: 15,
                                              height: 1.2,
                                            ),
                                          ),
                                          Text(
                                            '${loc.t('recipes_count', {'count': '${book.recipeIds.length}'})} · ${book.isPrivate ? loc.t('private') : loc.t('shared')}',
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
                        },
                      ),
                    const SizedBox(height: 26),

                    Text(
                      loc.t('recently_saved'),
                      style: LarderTheme.serif(size: 20),
                    ),
                    const SizedBox(height: 12),

                    if (saved.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: LarderColors.surfaceWarm,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: LarderColors.border),
                        ),
                        child: Text(
                          loc.t('no_results'),
                          textAlign: TextAlign.center,
                          style: LarderTheme.sans(
                            color: LarderColors.textSecondary,
                          ),
                        ),
                      )
                    else
                      ...saved.map((recipe) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: LarderPressScale(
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
                                    width: 58,
                                    height: 58,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                          '${recipe.prepMinutes} ${loc.t('min_short')} · ${recipe.category}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: LarderTheme.sans(
                                            size: 12,
                                            color: LarderColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.bookmark_rounded,
                                      color: LarderColors.terracotta,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        provider.toggleSaveRecipe(recipe.id),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    const SizedBox(height: 28),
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
