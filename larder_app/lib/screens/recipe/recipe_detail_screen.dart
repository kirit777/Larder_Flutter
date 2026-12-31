import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../models/recipe_models.dart';
import '../../providers/app_provider.dart';
import '../../widgets/larder_widgets.dart';

class RecipeDetailScreen extends StatefulWidget {
  final Recipe recipe;

  const RecipeDetailScreen({
    super.key,
    required this.recipe,
  });

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late int _servings;
  int _activeTab = 0; // 0: Ingredients, 1: Read Recipe (Instructions)

  @override
  void initState() {
    super.initState();
    _servings = widget.recipe.defaultServings;
  }

  void _shareRecipe() {
    final r = widget.recipe;
    final ingList = r.ingredients
        .map((e) => '- ${e.measure} ${e.name}'.trim())
        .join('\n');
    final stepList = r.steps
        .map((s) => '${s.stepNumber}. ${s.instruction}')
        .join('\n');
    Share.share(
      '${r.title}\n\n${r.description}\n\nIngredients:\n$ingList\n\nInstructions:\n$stepList\n\nShared via Larder',
    );
  }

  void _showAddToPlanSheet(
    BuildContext context,
    AppProvider provider,
    AppLocalizations loc,
  ) {
    String selectedMeal = 'Dinner';
    int selectedDayOffset = 0;
    final mealTypes = ['Breakfast', 'Brunch', 'Lunch', 'Dinner'];
    final now = DateTime.now();
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

    showModalBottomSheet(
      context: context,
      backgroundColor: LarderColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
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
                    Text(
                      loc.t('add_to_plan'),
                      style: LarderTheme.serif(size: 22),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 42,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: 7,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final d = now.add(Duration(days: i));
                          final active = selectedDayOffset == i;
                          return ChoiceChip(
                            label: Text('${weekdays[d.weekday - 1]} ${months[d.month - 1]} ${d.day}'),
                            selected: active,
                            selectedColor: LarderColors.terracotta,
                            backgroundColor: LarderColors.surface,
                            labelStyle: LarderTheme.sans(
                              size: 12.5,
                              weight: FontWeight.w600,
                              color: active ? Colors.white : LarderColors.textPrimary,
                            ),
                            side: BorderSide(
                              color: active ? LarderColors.terracotta : LarderColors.border,
                            ),
                            onSelected: (_) => setModalState(() => selectedDayOffset = i),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: mealTypes.map((m) {
                        final active = selectedMeal == m;
                        return ChoiceChip(
                          label: Text(m),
                          selected: active,
                          selectedColor: LarderColors.sage,
                          backgroundColor: LarderColors.surface,
                          labelStyle: LarderTheme.sans(
                            size: 12.5,
                            weight: FontWeight.w600,
                            color: active ? LarderColors.sageDark : LarderColors.textPrimary,
                          ),
                          side: BorderSide(
                            color: active ? LarderColors.sage : LarderColors.border,
                          ),
                          onSelected: (_) => setModalState(() => selectedMeal = m),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    LarderPrimaryButton(
                      label: loc.t('add_to_plan'),
                      trailingIcon: Icons.check_rounded,
                      onPressed: () async {
                        final dateIso = now
                            .add(Duration(days: selectedDayOffset))
                            .toIso8601String()
                            .split('T')
                            .first;
                        await provider.addMealPlan(
                          dateIso: dateIso,
                          mealType: selectedMeal,
                          recipeId: widget.recipe.id,
                          servings: _servings,
                          recipe: widget.recipe,
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${widget.recipe.title} → $selectedMeal'),
                              backgroundColor: LarderColors.sageDark,
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showSaveToCookbookSheet(
    BuildContext context,
    AppProvider provider,
    AppLocalizations loc,
  ) {
    final newBookCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: LarderColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final books = context.watch<AppProvider>().cookbooks;
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.viewInsetsOf(ctx).bottom + 20,
              ),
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
                  Text(
                    loc.t('save_to_cookbook'),
                    style: LarderTheme.serif(size: 22),
                  ),
                  const SizedBox(height: 14),
                  if (books.isNotEmpty)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: books.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final book = books[i];
                          final alreadyIn = book.recipeIds.contains(widget.recipe.id);
                          return LarderPressScale(
                            onTap: () async {
                              await provider.addRecipeToCookbook(
                                book.id,
                                widget.recipe.id,
                                recipe: widget.recipe,
                              );
                              if (!provider.isRecipeSaved(widget.recipe.id)) {
                                await provider.toggleSaveRecipe(widget.recipe.id, recipe: widget.recipe);
                              }
                              if (ctx.mounted) Navigator.of(ctx).pop();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      loc.t('added_to_cookbook', {'name': book.title}),
                                    ),
                                    backgroundColor: LarderColors.sageDark,
                                  ),
                                );
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: alreadyIn
                                    ? LarderColors.sageSoft
                                    : LarderColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: alreadyIn
                                      ? LarderColors.sageDark
                                      : LarderColors.border,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.menu_book_rounded,
                                    size: 19,
                                    color: alreadyIn
                                        ? LarderColors.sageDark
                                        : LarderColors.terracotta,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      book.title,
                                      style: LarderTheme.sans(
                                        size: 14,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    alreadyIn
                                        ? Icons.check_circle_rounded
                                        : Icons.add_circle_outline_rounded,
                                    size: 20,
                                    color: alreadyIn
                                        ? LarderColors.sageDark
                                        : LarderColors.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: newBookCtrl,
                          decoration: InputDecoration(
                            hintText: loc.t('new_cookbook'),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      LarderPressScale(
                        onTap: () async {
                          final name = newBookCtrl.text.trim();
                          if (name.isEmpty) return;
                          await provider.createCookbook(name);
                          final created = provider.cookbooks.last;
                          await provider.addRecipeToCookbook(
                            created.id,
                            widget.recipe.id,
                            recipe: widget.recipe,
                          );
                          if (!provider.isRecipeSaved(widget.recipe.id)) {
                            await provider.toggleSaveRecipe(widget.recipe.id, recipe: widget.recipe);
                          }
                          if (ctx.mounted) Navigator.of(ctx).pop();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  loc.t('added_to_cookbook', {'name': name}),
                                ),
                                backgroundColor: LarderColors.sageDark,
                              ),
                            );
                          }
                        },
                        child: Container(
                          height: 46,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          decoration: BoxDecoration(
                            color: LarderColors.terracotta,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            loc.t('add'),
                            style: LarderTheme.sans(
                              size: 13.5,
                              weight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final recipe = widget.recipe;
    final match = provider.matchForRecipe(recipe);
    final saved = provider.isRecipeSaved(recipe.id);
    final isWide = Responsive.isTwoColumn(context);

    final heroSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Hero(
          tag: 'recipe_img_${recipe.id}',
          child: LarderRecipeImage(
            imageUrl: recipe.imageUrl,
            localImagePath: recipe.localImagePath,
            width: double.infinity,
            height: isWide ? 310 : 250,
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: LarderColors.sage,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                loc.t('in_pantry_badge', {
                  'have': '${match.matchedCount}',
                  'total': '${match.totalCount}',
                }),
                style: LarderTheme.sans(
                  size: 11.5,
                  weight: FontWeight.w700,
                  color: LarderColors.sageDark,
                ),
              ),
            ),
            Text(
              '${recipe.area} · ${recipe.category}',
              style: LarderTheme.sans(
                size: 12.5,
                color: LarderColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          recipe.title,
          style: LarderTheme.serif(
            size: Responsive.scaleFont(context, 28, tabletSize: 32),
            height: 1.15,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          recipe.description,
          style: LarderTheme.sans(
            size: 14,
            color: LarderColors.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            color: LarderColors.surfaceWarm,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: LarderColors.border),
          ),
          child: Row(
            children: [
              _metricCell(
                loc.t('total_time'),
                '${recipe.prepMinutes} ${loc.t('min_short')}',
              ),
              Container(width: 1, height: 32, color: LarderColors.border),
              _metricCell(loc.t('skill'), recipe.difficulty),
              Container(width: 1, height: 32, color: LarderColors.border),
              _metricCell(
                loc.t('per_serving'),
                '${recipe.calories} ${loc.t('kcal')}',
              ),
            ],
          ),
        ),
      ],
    );

    final ingredientsSection = Column(
      key: const ValueKey('tab_ingredients'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                loc.t('ingredients'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LarderTheme.serif(size: 21),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: LarderColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: LarderColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _stepperBtn(Icons.remove_rounded, () {
                    if (_servings > 1) setState(() => _servings--);
                  }),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      loc.t('servings_label', {'count': '$_servings'}),
                      style: LarderTheme.sans(
                        size: 12.5,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _stepperBtn(Icons.add_rounded, () {
                    if (_servings < 20) setState(() => _servings++);
                  }),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...recipe.ingredients.map((ing) {
          final inPantry = provider.isIngredientInPantry(ing.name);
          final scaled = ing.formattedMeasure(
            recipe.defaultServings,
            _servings,
            provider.profile.metricMeasurements,
          );
          return Container(
            margin: const EdgeInsets.only(bottom: 9),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: LarderColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: LarderColors.borderSubtle),
            ),
            child: Row(
              children: [
                Icon(
                  inPantry
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 18,
                  color: inPantry ? LarderColors.sageDark : LarderColors.textMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    ing.name,
                    style: LarderTheme.sans(
                      size: 13.5,
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  scaled,
                  style: LarderTheme.sans(
                    size: 13,
                    weight: FontWeight.w600,
                    color: LarderColors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 10),
        LarderPressScale(
          onTap: () => setState(() => _activeTab = 1),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: LarderColors.surfaceWarm,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: LarderColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '${loc.t('read_recipe')} (${recipe.steps.length})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LarderTheme.sans(
                      size: 13.5,
                      weight: FontWeight.w700,
                      color: LarderColors.terracotta,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: LarderColors.terracotta,
                ),
              ],
            ),
          ),
        ),
      ],
    );

    final instructionsSection = Column(
      key: const ValueKey('tab_instructions'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                loc.t('instructions'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LarderTheme.serif(size: 21),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                '${recipe.steps.length} ${loc.t('steps_label').toLowerCase()}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: LarderTheme.sans(
                  size: 12,
                  weight: FontWeight.w600,
                  color: LarderColors.textMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...recipe.steps.map((step) {
          final mins = (step.durationSeconds / 60).round();
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: LarderColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: LarderColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: LarderColors.terracottaSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        loc.t('step_label', {'n': '${step.stepNumber}'}),
                        style: LarderTheme.mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: LarderColors.terracotta,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (mins > 0)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.timer_outlined,
                            size: 14,
                            color: LarderColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$mins ${loc.t('min_short')}',
                            style: LarderTheme.sans(
                              size: 12,
                              weight: FontWeight.w600,
                              color: LarderColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                if (step.title.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    step.title,
                    style: LarderTheme.serif(size: 17, height: 1.2),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  step.instruction,
                  style: LarderTheme.sans(
                    size: 14,
                    color: LarderColors.textSecondary,
                    height: 1.6,
                  ),
                ),
                if (step.ingredientsUsed.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: step.ingredientsUsed.map((ing) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: LarderColors.surfaceWarm,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: LarderColors.borderSubtle),
                        ),
                        child: Text(
                          ing,
                          style: LarderTheme.sans(
                            size: 11.5,
                            weight: FontWeight.w600,
                            color: LarderColors.textPrimary,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );

    final sectionSwitcher = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: LarderColors.surfaceWarm,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: LarderColors.border),
      ),
      child: Row(
        children: [
          _sectionPill('${loc.t('ingredients')} (${recipe.ingredients.length})', 0),
          _sectionPill('${loc.t('read_recipe')} (${recipe.steps.length})', 1),
        ],
      ),
    );

    final rightTabContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionSwitcher,
        const SizedBox(height: 18),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _activeTab == 0 ? ingredientsSection : instructionsSection,
        ),
      ],
    );

    return Scaffold(
      backgroundColor: LarderColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: Responsive.horizontalPadding(context),
                vertical: 10,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  LarderCircleButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  Row(
                    children: [
                      LarderCircleButton(
                        icon: Icons.library_add_outlined,
                        onTap: () => _showSaveToCookbookSheet(context, provider, loc),
                      ),
                      const SizedBox(width: 8),
                      LarderCircleButton(
                        icon: saved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        iconColor: saved
                            ? LarderColors.terracotta
                            : LarderColors.textPrimary,
                        onTap: () => provider.toggleSaveRecipe(recipe.id, recipe: recipe),
                      ),
                      const SizedBox(width: 8),
                      LarderCircleButton(
                        icon: Icons.ios_share_rounded,
                        onTap: _shareRecipe,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Scrollable body
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                child: ResponsiveContainer(
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 5, child: heroSection),
                            const SizedBox(width: 28),
                            Expanded(flex: 5, child: rightTabContent),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            heroSection,
                            const SizedBox(height: 22),
                            rightTabContent,
                          ],
                        ),
                ),
              ),
            ),

            // Sticky Bottom CTA Bar
            Container(
              padding: EdgeInsets.fromLTRB(
                Responsive.horizontalPadding(context),
                12,
                Responsive.horizontalPadding(context),
                14,
              ),
              decoration: const BoxDecoration(
                color: LarderColors.background,
                border: Border(
                  top: BorderSide(color: LarderColors.borderSubtle),
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: Responsive.maxContentWidth(context),
                  ),
                  child: Row(
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 54, maxWidth: 118),
                        child: LarderPressScale(
                          onTap: () => _showAddToPlanSheet(context, provider, loc),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 54),
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                            decoration: BoxDecoration(
                              color: LarderColors.sage,
                              borderRadius: BorderRadius.circular(28),
                            ),
                            alignment: Alignment.center,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                loc.t('plan'),
                                maxLines: 1,
                                style: LarderTheme.sans(
                                  size: 14,
                                  weight: FontWeight.w700,
                                  color: LarderColors.sageDark,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: LarderPrimaryButton(
                          label: loc.t('start_guided'),
                          leadingIcon: Icons.menu_book_rounded,
                          onPressed: () => Navigator.of(context).pushNamed(
                            '/guided-cooking',
                            arguments: recipe,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionPill(String label, int index) {
    final active = _activeTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
          decoration: BoxDecoration(
            color: active ? LarderColors.terracotta : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                style: LarderTheme.sans(
                  size: 12.5,
                  weight: FontWeight.w700,
                  color: active ? Colors.white : LarderColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _metricCell(String label, String value) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: LarderTheme.sans(
                  size: 11,
                  color: LarderColors.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: LarderTheme.sans(
                  size: 14,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepperBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: const BoxDecoration(
          color: LarderColors.surfaceWarm,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 16, color: LarderColors.textPrimary),
      ),
    );
  }
}
