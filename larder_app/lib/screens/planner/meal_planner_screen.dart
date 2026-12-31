import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../models/recipe_models.dart';
import '../../providers/app_provider.dart';
import '../../services/meal_reminder_service.dart';
import '../../widgets/larder_widgets.dart';

class MealPlannerScreen extends StatefulWidget {
  final void Function(int tabIndex) onSwitchTab;

  const MealPlannerScreen({
    super.key,
    required this.onSwitchTab,
  });

  @override
  State<MealPlannerScreen> createState() => _MealPlannerScreenState();
}

class _MealPlannerScreenState extends State<MealPlannerScreen> {
  int _activeSegment = 0; // 0: Week Plan, 1: Grocery List
  final TextEditingController _groceryInput = TextEditingController();

  @override
  void dispose() {
    _groceryInput.dispose();
    super.dispose();
  }

  String _weekRangeHeader() {
    final now = DateTime.now();
    final end = now.add(const Duration(days: 6));
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[now.month - 1]} ${now.day} – ${months[end.month - 1]} ${end.day}';
  }

  String _formatDateLabel(String iso) {
    final date = DateTime.tryParse(iso);
    if (date == null) return iso;
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    const days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    const months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    final base = '${days[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
    return isToday ? 'TODAY · $base' : base;
  }

  void _openAddMealSheet(BuildContext context, AppProvider provider, AppLocalizations loc) {
    if (provider.allRecipes.isEmpty) return;
    Recipe selectedRecipe = provider.allRecipes.first;
    String selectedMealType = 'Dinner';
    int dayOffset = 0;
    final now = DateTime.now();
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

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
                    Text(
                      loc.t('add_to_plan'),
                      style: LarderTheme.serif(size: 22),
                    ),
                    const SizedBox(height: 14),
                    // Pick day
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: 7,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final d = now.add(Duration(days: i));
                          final active = dayOffset == i;
                          return ChoiceChip(
                            label: Text('${weekdays[d.weekday - 1]} ${months[d.month - 1]} ${d.day}'),
                            selected: active,
                            selectedColor: LarderColors.terracotta,
                            backgroundColor: LarderColors.surface,
                            labelStyle: LarderTheme.sans(
                              size: 12,
                              weight: FontWeight.w600,
                              color: active ? Colors.white : LarderColors.textPrimary,
                            ),
                            side: BorderSide(
                              color: active ? LarderColors.terracotta : LarderColors.border,
                            ),
                            onSelected: (_) => setModalState(() => dayOffset = i),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Pick meal slot
                    Wrap(
                      spacing: 8,
                      children: ['Breakfast', 'Brunch', 'Lunch', 'Dinner'].map((type) {
                        final active = selectedMealType == type;
                        return ChoiceChip(
                          label: Text(type),
                          selected: active,
                          selectedColor: LarderColors.sage,
                          backgroundColor: LarderColors.surface,
                          labelStyle: LarderTheme.sans(
                            size: 12,
                            weight: FontWeight.w600,
                            color: active ? LarderColors.sageDark : LarderColors.textPrimary,
                          ),
                          side: BorderSide(
                            color: active ? LarderColors.sage : LarderColors.border,
                          ),
                          onSelected: (_) => setModalState(() => selectedMealType = type),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    // Pick recipe
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: provider.allRecipes.length.clamp(0, 12),
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final r = provider.allRecipes[i];
                          final picked = r.id == selectedRecipe.id;
                          return LarderPressScale(
                            onTap: () => setModalState(() => selectedRecipe = r),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: picked
                                    ? LarderColors.terracottaSoft
                                    : LarderColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: picked
                                      ? LarderColors.terracotta
                                      : LarderColors.border,
                                ),
                              ),
                              child: Row(
                                children: [
                                  LarderRecipeImage(
                                    imageUrl: r.imageUrl,
                                    localImagePath: r.localImagePath,
                                    width: 44,
                                    height: 44,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      r.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: LarderTheme.sans(
                                        size: 13.5,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    picked
                                        ? Icons.check_circle_rounded
                                        : Icons.circle_outlined,
                                    color: picked
                                        ? LarderColors.terracotta
                                        : LarderColors.textMuted,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    LarderPrimaryButton(
                      label: loc.t('add_to_plan'),
                      trailingIcon: Icons.check_rounded,
                      onPressed: () async {
                        final iso = now
                            .add(Duration(days: dayOffset))
                            .toIso8601String()
                            .split('T')
                            .first;
                        await provider.addMealPlan(
                          dateIso: iso,
                          mealType: selectedMealType,
                          recipeId: selectedRecipe.id,
                          servings: selectedRecipe.defaultServings,
                          recipe: selectedRecipe,
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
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

    return Scaffold(
      backgroundColor: LarderColors.background,
      body: SafeArea(
        child: Column(
          children: [
            ResponsiveContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 14),
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _weekRangeHeader(),
                              style: LarderTheme.sans(
                                size: 12,
                                color: LarderColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              loc.t('meal_planner'),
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
                            onTap: () => _openAddMealSheet(context, provider, loc),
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
                  const SizedBox(height: 16),

                  // Segmented Pill Switch
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: LarderColors.surfaceWarm,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: LarderColors.border),
                    ),
                    child: Row(
                      children: [
                        _segmentTab(loc.t('week_plan'), 0),
                        _segmentTab(
                          loc.t('grocery_list', {
                            'count': '${provider.uncheckedGroceryCount}',
                          }),
                          1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),

            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: _activeSegment == 0
                    ? _buildWeekPlanView(context, loc, provider)
                    : _buildGroceryListView(context, loc, provider),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _segmentTab(String label, int index) {
    final active = _activeSegment == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeSegment = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
            color: active ? LarderColors.terracotta : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                style: LarderTheme.sans(
                  size: 13,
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

  Widget _buildWeekPlanView(
    BuildContext context,
    AppLocalizations loc,
    AppProvider provider,
  ) {
    final entries = provider.mealPlans;
    if (entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 40,
                color: LarderColors.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                loc.t('weekly_meal_plan'),
                style: LarderTheme.serif(size: 20),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 210,
                child: LarderPrimaryButton(
                  label: loc.t('add_to_plan'),
                  leadingIcon: Icons.add_rounded,
                  onPressed: () => _openAddMealSheet(context, provider, loc),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Group meal plan entries by dateIso
    final Map<String, List<MealPlanEntry>> grouped = {};
    for (final e in entries) {
      grouped.putIfAbsent(e.dateIso, () => []).add(e);
    }
    final dates = grouped.keys.toList()..sort();

    return ListView.builder(
      key: const ValueKey('week_plan'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 28),
      itemCount: dates.length,
      itemBuilder: (context, index) {
        final dateIso = dates[index];
        final dayEntries = grouped[dateIso]!;
        return ResponsiveContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _formatDateLabel(dateIso),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LarderTheme.mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: index == 0
                              ? LarderColors.terracotta
                              : LarderColors.textMuted,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (index == 0)
                      Builder(builder: (_) {
                        final firstRecipe =
                            provider.findRecipeById(dayEntries.first.recipeId);
                        if (firstRecipe == null) return const SizedBox.shrink();
                        final match = provider.matchForRecipe(firstRecipe);
                        return Text(
                          loc.t('in_pantry_badge', {
                            'have': '${match.matchedCount}',
                            'total': '${match.totalCount}',
                          }),
                          style: LarderTheme.sans(
                            size: 11.5,
                            weight: FontWeight.w600,
                            color: LarderColors.sageDark,
                          ),
                        );
                      }),
                  ],
                ),
              ),
              ...dayEntries.map((entry) {
                final recipe = provider.findRecipeById(entry.recipeId);
                if (recipe == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Dismissible(
                    key: ValueKey(entry.id),
                    direction: DismissDirection.endToStart,
                    onDismissed: (_) => provider.removeMealPlan(entry.id),
                    background: Container(
                      alignment: AlignmentDirectional.centerEnd,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: LarderColors.danger.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: LarderColors.danger,
                      ),
                    ),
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
                              width: 60,
                              height: 60,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    recipe.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: LarderTheme.sans(
                                      size: 14.5,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${entry.mealType} · ${recipe.prepMinutes} ${loc.t('min_short')} · ${loc.t('servings_label', {'count': '${entry.servings}'})}',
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
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: MealReminderService.instance.reminderSummaryLabel(entry),
                              icon: const Icon(
                                Icons.notifications_active_outlined,
                                color: LarderColors.sageDark,
                                size: 20,
                              ),
                              onPressed: () => Navigator.of(context).pushNamed(
                                '/meal-reminder',
                                arguments: MealReminderPayload(
                                  entryId: entry.id,
                                  recipeId: entry.recipeId,
                                  recipeTitle: recipe.title,
                                  mealType: entry.mealType,
                                  dateIso: entry.dateIso,
                                  servings: entry.servings,
                                  isDirectReminder: true,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.play_circle_outline_rounded,
                                color: LarderColors.terracotta,
                                size: 22,
                              ),
                              onPressed: () => Navigator.of(context).pushNamed(
                                '/guided-cooking',
                                arguments: recipe,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGroceryListView(
    BuildContext context,
    AppLocalizations loc,
    AppProvider provider,
  ) {
    final items = provider.groceries;

    return ListView(
      key: const ValueKey('grocery_list'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        ResponsiveContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Quick-add grocery input
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _groceryInput,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (val) {
                        provider.addManualGroceryItem(val);
                        _groceryInput.clear();
                      },
                      decoration: InputDecoration(
                        hintText: loc.t('add_ingredient_hint'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 118),
                    child: LarderPressScale(
                      onTap: () {
                        provider.addManualGroceryItem(_groceryInput.text);
                        _groceryInput.clear();
                      },
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: LarderColors.terracotta,
                          borderRadius: BorderRadius.circular(14),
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
              const SizedBox(height: 16),

              if (items.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: LarderColors.surfaceWarm,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: LarderColors.border),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 32,
                        color: LarderColors.sageDark,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        loc.t('ready_to_cook'),
                        style: LarderTheme.serif(size: 18),
                      ),
                    ],
                  ),
                )
              else
                ...items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: LarderPressScale(
                      onTap: () => provider.toggleGroceryItem(item.id),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: item.isChecked
                              ? LarderColors.surfaceWarm
                              : LarderColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: LarderColors.border),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              item.isChecked
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: item.isChecked
                                  ? LarderColors.sageDark
                                  : LarderColors.textMuted,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: LarderTheme.sans(
                                      size: 14,
                                      weight: FontWeight.w600,
                                      color: item.isChecked
                                          ? LarderColors.textMuted
                                          : LarderColors.textPrimary,
                                    ).copyWith(
                                      decoration: item.isChecked
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  if (item.recipeTitle.isNotEmpty)
                                    Text(
                                      item.recipeTitle,
                                      style: LarderTheme.sans(
                                        size: 11.5,
                                        color: LarderColors.textMuted,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (item.measure.isNotEmpty)
                              Text(
                                item.measure,
                                style: LarderTheme.sans(
                                  size: 12.5,
                                  weight: FontWeight.w600,
                                  color: LarderColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }
}
