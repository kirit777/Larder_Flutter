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
    Share.share('${r.title}\n\n${r.description}\n\nIngredients:\n$ingList\n\nShared via Larder');
  }

  void _showAddToPlanSheet(BuildContext context, AppProvider provider, AppLocalizations loc) {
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

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final recipe = widget.recipe;
    final match = provider.matchForRecipe(recipe);
    final saved = provider.isRecipeSaved(recipe.id);
    final isWide = Responsive.isTablet(context);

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
          style: LarderTheme.serif(size: 28, height: 1.15),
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              loc.t('ingredients'),
              style: LarderTheme.serif(size: 21),
            ),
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
                        icon: saved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        iconColor: saved
                            ? LarderColors.terracotta
                            : LarderColors.textPrimary,
                        onTap: () => provider.toggleSaveRecipe(recipe.id),
                      ),
                      const SizedBox(width: 10),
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
                            Expanded(flex: 5, child: ingredientsSection),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            heroSection,
                            const SizedBox(height: 24),
                            ingredientsSection,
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
                      LarderPressScale(
                        onTap: () => _showAddToPlanSheet(context, provider, loc),
                        child: Container(
                          height: 52,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: LarderColors.sage,
                            borderRadius: BorderRadius.circular(26),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            loc.t('plan'),
                            style: LarderTheme.sans(
                              size: 14,
                              weight: FontWeight.w700,
                              color: LarderColors.sageDark,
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

  Widget _metricCell(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LarderTheme.sans(
              size: 11,
              color: LarderColors.textMuted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LarderTheme.sans(
              size: 14,
              weight: FontWeight.w700,
            ),
          ),
        ],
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
