import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/recipe_models.dart';

typedef RecipeCacheMap = Map<String, Recipe>;

class LocalStorageService {
  static const _kProfile = 'larder_user_profile_v2';
  static const _kLanguage = 'larder_language_code_v2';
  static const _kUserRecipes = 'larder_user_recipes_v2';
  static const _kPantry = 'larder_pantry_items_v2';
  static const _kSavedIds = 'larder_saved_recipe_ids_v2';
  static const _kCookbooks = 'larder_cookbooks_v2';
  static const _kMealPlans = 'larder_meal_plans_v2';
  static const _kGroceries = 'larder_groceries_v2';
  static const _kPremiumDemo = 'larder_premium_demo_v2';
  static const _kCachedRecipes = 'larder_cached_recipes_v2';

  Future<UserProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kProfile);
    if (raw == null) return const UserProfile();
    return UserProfile.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
  }

  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kProfile, jsonEncode(profile.toJson()));
  }

  Future<String> loadLanguageCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kLanguage) ?? 'en';
  }

  Future<void> saveLanguageCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLanguage, code);
  }

  Future<List<Recipe>> loadUserRecipes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kUserRecipes);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Recipe.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveUserRecipes(List<Recipe> recipes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kUserRecipes,
      jsonEncode(recipes.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<String>> loadPantry() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_kPantry) ?? [];
  }

  Future<void> savePantry(List<String> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kPantry, items);
  }

  Future<List<String>> loadSavedRecipeIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_kSavedIds) ?? [];
  }

  Future<void> saveSavedRecipeIds(List<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kSavedIds, ids);
  }

  Future<List<Cookbook>> loadCookbooks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kCookbooks);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Cookbook.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveCookbooks(List<Cookbook> cookbooks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kCookbooks,
      jsonEncode(cookbooks.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<MealPlanEntry>> loadMealPlans() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kMealPlans);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => MealPlanEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveMealPlans(List<MealPlanEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kMealPlans,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<GroceryItem>> loadGroceries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kGroceries);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => GroceryItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveGroceries(List<GroceryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kGroceries,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<bool> loadPremiumDemo() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kPremiumDemo) ?? false;
  }

  Future<void> savePremiumDemo(bool active) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPremiumDemo, active);
  }

  Future<RecipeCacheMap> loadCachedRecipes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kCachedRecipes);
    if (raw == null) return {};
    final list = jsonDecode(raw) as List<dynamic>;
    final map = <String, Recipe>{};
    for (final item in list) {
      final r = Recipe.fromJson(Map<String, dynamic>.from(item as Map));
      map[r.id] = r;
    }
    return map;
  }

  Future<void> saveCachedRecipes(RecipeCacheMap recipes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kCachedRecipes,
      jsonEncode(recipes.values.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> resetAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
