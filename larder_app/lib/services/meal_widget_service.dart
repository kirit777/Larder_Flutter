import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/recipe_models.dart';

class MealWidgetService {
  MealWidgetService._();
  static final MealWidgetService instance = MealWidgetService._();

  static const MethodChannel _channel = MethodChannel('com.larder/widget');

  static int _mealOrder(String mealType) {
    switch (mealType.toLowerCase()) {
      case 'breakfast':
        return 0;
      case 'brunch':
        return 1;
      case 'lunch':
        return 2;
      default:
        return 3;
    }
  }

  static String _formatDateLabel(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(parsed.year, parsed.month, parsed.day);
    final diff = target.difference(today).inDays;

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final shortDate = '${months[parsed.month - 1]} ${parsed.day}';

    if (diff == 0) return 'Today · $shortDate';
    if (diff == 1) return 'Tomorrow · $shortDate';
    return '${weekdays[parsed.weekday - 1]}, $shortDate';
  }

  Future<void> syncMealPlans({
    required List<MealPlanEntry> entries,
    required Recipe? Function(String recipeId) resolveRecipe,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;

    try {
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);

      final upcoming = entries.where((e) {
        final d = DateTime.tryParse(e.dateIso);
        if (d == null) return true;
        return !DateTime(d.year, d.month, d.day).isBefore(todayStart);
      }).toList()
        ..sort((a, b) {
          final cmp = a.dateIso.compareTo(b.dateIso);
          if (cmp != 0) return cmp;
          return _mealOrder(a.mealType).compareTo(_mealOrder(b.mealType));
        });

      final items = upcoming.map((entry) {
        final recipe = resolveRecipe(entry.recipeId);
        return {
          'id': entry.id,
          'title': recipe?.title ?? 'Planned Recipe',
          'mealType': entry.mealType,
          'dateLabel': _formatDateLabel(entry.dateIso),
          'servingsLabel': '${entry.servings} servings',
        };
      }).toList();

      await _channel.invokeMethod('updateMealWidget', {
        'mealsJson': jsonEncode(items),
        'count': items.length,
      });
    } catch (_) {}
  }
}
