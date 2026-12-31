import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../models/recipe_models.dart';
import '../../providers/app_provider.dart';
import '../../services/meal_reminder_service.dart';
import '../../widgets/larder_widgets.dart';

class MealReminderScreen extends StatefulWidget {
  final MealReminderPayload payload;

  const MealReminderScreen({
    super.key,
    required this.payload,
  });

  @override
  State<MealReminderScreen> createState() => _MealReminderScreenState();
}

class _MealReminderScreenState extends State<MealReminderScreen> {
  Recipe? _recipe;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _resolveRecipe());
  }

  Future<void> _resolveRecipe() async {
    final provider = context.read<AppProvider>();
    final resolved = await provider.resolveRecipesForIds([widget.payload.recipeId]);
    if (!mounted) return;
    setState(() {
      _recipe = resolved.isNotEmpty ? resolved.first : null;
      _loading = false;
    });
  }

  String _formatDate(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return iso;
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${days[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}';
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final recipe = _recipe;
    final match = recipe != null ? provider.matchForRecipe(recipe) : null;

    return Scaffold(
      backgroundColor: LarderColors.background,
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: Responsive.maxFormWidth(context),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const LarderLogoMark(size: 32, pulse: false),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: LarderColors.terracottaSoft,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          '${widget.payload.mealType.toUpperCase()} · ${loc.t('meal_reminder').toUpperCase()}',
                          style: LarderTheme.mono(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: LarderColors.terracotta,
                            letterSpacing: 0.9,
                          ),
                        ),
                      ),
                    ],
                  ),
                  LarderCircleButton(
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LarderFadeSlide(
                        delayMs: 30,
                        child: Text(
                          loc.t('time_to_cook', {'meal': widget.payload.mealType}),
                          style: LarderTheme.serif(
                            size: Responsive.scaleFont(context, 30, tabletSize: 34),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      LarderFadeSlide(
                        delayMs: 60,
                        child: Text(
                          '${_formatDate(widget.payload.dateIso)} · ${loc.t('servings_label', {'count': '${widget.payload.servings}'})}',
                          style: LarderTheme.sans(
                            size: 13.5,
                            color: LarderColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      if (_loading)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: const LarderShimmer(height: 220),
                        )
                      else if (recipe != null) ...[
                        LarderFadeSlide(
                          delayMs: 100,
                          child: Container(
                            decoration: BoxDecoration(
                              color: LarderColors.surface,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: LarderColors.border),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                LarderRecipeImage(
                                  imageUrl: recipe.imageUrl,
                                  localImagePath: recipe.localImagePath,
                                  width: double.infinity,
                                  height: 210,
                                  borderRadius: BorderRadius.zero,
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        recipe.title,
                                        style: LarderTheme.serif(size: 23),
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          _metaBadge(
                                            Icons.schedule_rounded,
                                            '${recipe.prepMinutes} ${loc.t('min_short')}',
                                          ),
                                          _metaBadge(
                                            Icons.local_fire_department_outlined,
                                            '${recipe.calories} ${loc.t('kcal')}',
                                          ),
                                          if (match != null)
                                            _metaBadge(
                                              Icons.kitchen_outlined,
                                              loc.t('in_pantry_badge', {
                                                'have': '${match.matchedCount}',
                                                'total': '${match.totalCount}',
                                              }),
                                              isSage: true,
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        if (recipe.ingredients.isNotEmpty)
                          LarderFadeSlide(
                            delayMs: 150,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: LarderColors.surfaceWarm,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: LarderColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    loc.t('ingredients'),
                                    style: LarderTheme.sans(
                                      size: 13.5,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: recipe.ingredients.take(8).map((ing) {
                                      final have =
                                          provider.isIngredientInPantry(ing.name);
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 11,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: have
                                              ? LarderColors.sageSoft
                                              : LarderColors.surface,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: have
                                                ? LarderColors.sage
                                                : LarderColors.border,
                                          ),
                                        ),
                                        child: Text(
                                          ing.name,
                                          style: LarderTheme.sans(
                                            size: 12,
                                            weight: FontWeight.w600,
                                            color: have
                                                ? LarderColors.sageDark
                                                : LarderColors.textPrimary,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ] else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: LarderColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: LarderColors.border),
                          ),
                          child: Text(
                            widget.payload.recipeTitle,
                            style: LarderTheme.serif(size: 22),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 16),
                child: Column(
                  children: [
                    if (recipe != null)
                      LarderPrimaryButton(
                        label: loc.t('start_guided'),
                        leadingIcon: Icons.play_arrow_rounded,
                        onPressed: () {
                          Navigator.of(context).pushReplacementNamed(
                            '/guided-cooking',
                            arguments: recipe,
                          );
                        },
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (recipe != null)
                          Expanded(
                            child: LarderPressScale(
                              onTap: () => Navigator.of(context)
                                  .pushReplacementNamed(
                                '/recipe-detail',
                                arguments: recipe,
                              ),
                              child: Container(
                                height: 48,
                                decoration: BoxDecoration(
                                  color: LarderColors.sage,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  loc.t('read_recipe'),
                                  style: LarderTheme.sans(
                                    size: 13.5,
                                    weight: FontWeight.w700,
                                    color: LarderColors.sageDark,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (recipe != null) const SizedBox(width: 10),
                        Expanded(
                          child: LarderPressScale(
                            onTap: () async {
                              await MealReminderService.instance
                                  .snoozeReminder(widget.payload);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(loc.t('snoozed_15m')),
                                  backgroundColor: LarderColors.sageDark,
                                ),
                              );
                              Navigator.of(context).maybePop();
                            },
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: LarderColors.surface,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: LarderColors.border),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                loc.t('snooze_15m'),
                                style: LarderTheme.sans(
                                  size: 13.5,
                                  weight: FontWeight.w700,
                                  color: LarderColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaBadge(IconData icon, String label, {bool isSage = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isSage ? LarderColors.sageSoft : LarderColors.surfaceWarm,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: isSage ? LarderColors.sageDark : LarderColors.textSecondary,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: LarderTheme.sans(
              size: 12,
              weight: FontWeight.w600,
              color: isSage ? LarderColors.sageDark : LarderColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
