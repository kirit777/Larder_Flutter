import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/catalog_models.dart';
import '../models/recipe_models.dart';
import '../services/image_cache_service.dart';
import '../services/local_storage_service.dart';
import '../services/meal_reminder_service.dart';
import '../services/meal_widget_service.dart';
import '../services/recipe_api_service.dart';

class PantryMatchResult {
  final int matchedCount;
  final int totalCount;
  final List<String> missingIngredients;

  const PantryMatchResult({
    required this.matchedCount,
    required this.totalCount,
    required this.missingIngredients,
  });

  double get ratio => totalCount == 0 ? 0 : matchedCount / totalCount;
  bool get isReadyToCook => totalCount > 0 && missingIngredients.isEmpty;
}

class AppProvider extends ChangeNotifier {
  final LocalStorageService _storage = LocalStorageService();
  final RecipeApiService _api = RecipeApiService();
  final Uuid _uuid = const Uuid();

  static const int _pageSize = 20;

  Future<void>? _initFuture;
  bool _isInitialized = false;
  bool _isLoadingRecipes = false;
  bool _isLoadingMore = false;
  bool _hasMoreRecipes = true;
  bool _isSearching = false;
  bool _isPremiumDemo = false;
  String? _recipeError;

  Locale _locale = const Locale('en');
  UserProfile _profile = const UserProfile();
  List<Recipe> _apiRecipes = [];
  List<Recipe> _userRecipes = [];
  List<Recipe> _searchResults = [];
  String _searchQuery = '';
  List<String> _pantryItems = [];
  List<String> _savedRecipeIds = [];
  List<Cookbook> _cookbooks = [];
  List<MealPlanEntry> _mealPlans = [];
  List<GroceryItem> _groceries = [];
  Map<String, Recipe> _cachedRecipes = {};
  final Map<String, Recipe> _sessionRecipes = {};

  Timer? _searchDebounce;

  bool get isInitialized => _isInitialized;
  bool get isLoadingRecipes => _isLoadingRecipes;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMoreRecipes => _hasMoreRecipes;
  bool get isSearching => _isSearching;
  bool get isPremiumDemo => _isPremiumDemo;
  String? get recipeError => _recipeError;
  Locale get locale => _locale;
  UserProfile get profile => _profile;
  String get searchQuery => _searchQuery;
  List<String> get pantryItems => List.unmodifiable(_pantryItems);
  List<String> get savedRecipeIds => List.unmodifiable(_savedRecipeIds);
  List<Cookbook> get cookbooks => List.unmodifiable(_cookbooks);
  List<MealPlanEntry> get mealPlans => List.unmodifiable(_mealPlans);
  List<GroceryItem> get groceries => List.unmodifiable(_groceries);
  bool get supportsRemoteSubmission => _api.supportsRemoteSubmission;

  /// Combines user-created recipes (saved on phone) with loaded API recipes.
  List<Recipe> get allRecipes => [..._userRecipes, ..._apiRecipes];

  List<Recipe> get displayedRecipes {
    if (_searchQuery.trim().isEmpty) return allRecipes;
    final q = _searchQuery.trim().toLowerCase();
    final localMatches = allRecipes.where((r) {
      return r.title.toLowerCase().contains(q) ||
          r.category.toLowerCase().contains(q) ||
          r.area.toLowerCase().contains(q) ||
          r.ingredients.any((i) => i.name.toLowerCase().contains(q));
    }).toList();

    final seen = localMatches.map((e) => e.id).toSet();
    final merged = [...localMatches];
    for (final r in _searchResults) {
      if (seen.add(r.id)) merged.add(r);
    }
    return merged;
  }

  Recipe? get tonightsPick {
    if (allRecipes.isEmpty) return null;
    if (_pantryItems.isEmpty) return allRecipes.first;
    return recipesSortedByPantryMatch.first;
  }

  List<Recipe> get recipesSortedByPantryMatch {
    final list = List<Recipe>.from(allRecipes);
    list.sort((a, b) {
      final ma = matchForRecipe(a);
      final mb = matchForRecipe(b);
      final cmp = mb.ratio.compareTo(ma.ratio);
      if (cmp != 0) return cmp;
      return mb.matchedCount.compareTo(ma.matchedCount);
    });
    return list;
  }

  List<Recipe> get savedRecipes {
    return _savedRecipeIds.map(findRecipeById).whereType<Recipe>().toList();
  }

  int get readyToCookCount => _pantryItems.isEmpty
      ? 0
      : allRecipes.where((r) => matchForRecipe(r).ratio >= 0.6).length;

  int get uncheckedGroceryCount =>
      _groceries.where((g) => !g.isChecked).length;

  Future<void> initialize() {
    _initFuture ??= _runInitialize();
    return _initFuture!;
  }

  Future<void> _runInitialize() async {
    final results = await Future.wait([
      _storage.loadProfile(),
      _storage.loadLanguageCode(),
      _storage.loadUserRecipes(),
      _storage.loadPantry(),
      _storage.loadSavedRecipeIds(),
      _storage.loadCookbooks(),
      _storage.loadMealPlans(),
      _storage.loadGroceries(),
      _storage.loadPremiumDemo(),
      _storage.loadCachedRecipes(),
    ]);

    _profile = results[0] as UserProfile;
    _locale = Locale(results[1] as String);
    _userRecipes = results[2] as List<Recipe>;
    _pantryItems = results[3] as List<String>;
    _savedRecipeIds = results[4] as List<String>;
    _cookbooks = results[5] as List<Cookbook>;
    _mealPlans = results[6] as List<MealPlanEntry>;
    _groceries = results[7] as List<GroceryItem>;
    _isPremiumDemo = results[8] as bool;
    _cachedRecipes = results[9] as Map<String, Recipe>;

    _isInitialized = true;
    notifyListeners();

    // Fetch first 20 recipes in the background so SplashScreen never stalls
    unawaited(refreshRecipes());
    unawaited(_hydrateMissingReferencedRecipes());
    unawaited(_syncRemindersAndWidget());
  }

  Future<void> refreshRecipes() async {
    if (_isLoadingRecipes) return;
    _isLoadingRecipes = true;
    _recipeError = null;
    _api.resetPagination();
    _hasMoreRecipes = true;
    notifyListeners();

    try {
      final page = await _api.fetchNextPage(pageSize: _pageSize);
      _apiRecipes = page.recipes;
      _hasMoreRecipes = page.hasMore;
      _recipeError = null;
      _syncGroceriesFromMealPlan();
      unawaited(LarderImageCache.prewarmUrls(page.recipes.map((r) => r.imageUrl)));
    } catch (e) {
      if (_apiRecipes.isEmpty) {
        _recipeError = e.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      _isLoadingRecipes = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreRecipes() async {
    if (_isLoadingMore ||
        _isLoadingRecipes ||
        !_hasMoreRecipes ||
        _searchQuery.trim().isNotEmpty) {
      return;
    }

    _isLoadingMore = true;
    notifyListeners();

    try {
      final existingIds = _apiRecipes.map((r) => r.id).toSet();
      final page = await _api.fetchNextPage(
        pageSize: _pageSize,
        excludeIds: existingIds,
      );
      if (page.recipes.isNotEmpty) {
        _apiRecipes = [..._apiRecipes, ...page.recipes];
        unawaited(
          LarderImageCache.prewarmUrls(page.recipes.map((r) => r.imageUrl)),
        );
      }
      _hasMoreRecipes = page.hasMore && page.recipes.isNotEmpty;
    } catch (_) {
      // Keep already loaded recipes intact if a subsequent page fails
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();

    _searchDebounce?.cancel();
    if (query.trim().length < 2) {
      _searchResults = [];
      _isSearching = false;
      notifyListeners();
      return;
    }

    _isSearching = true;
    notifyListeners();
    _searchDebounce = Timer(const Duration(milliseconds: 420), () async {
      try {
        _searchResults = await _api.searchRecipes(query);
      } finally {
        _isSearching = false;
        notifyListeners();
      }
    });
  }

  Future<List<Recipe>> fetchCuisineRecipes(
    CuisineItem cuisine, {
    bool forceRefresh = false,
  }) async {
    final apiList = await _api.fetchRecipesByCuisine(
      cuisine,
      forceRefresh: forceRefresh,
    );
    final areaLower = cuisine.mealDbArea.toLowerCase();
    final matchingLocal = _userRecipes.where((r) {
      return r.area.toLowerCase() == areaLower ||
          r.tags.any((t) => t.toLowerCase() == areaLower);
    }).toList();

    final seen = <String>{};
    final merged = <Recipe>[];
    for (final r in [...matchingLocal, ...apiList]) {
      if (seen.add(r.id)) merged.add(r);
    }
    for (final r in merged) {
      _sessionRecipes[r.id] = r;
    }
    unawaited(LarderImageCache.prewarmUrls(merged.map((r) => r.imageUrl)));
    return merged;
  }

  Future<List<Recipe>> fetchCategoryRecipes(
    FoodCategoryItem category, {
    bool forceRefresh = false,
  }) async {
    final apiList = await _api.fetchRecipesByCategory(
      category,
      forceRefresh: forceRefresh,
    );
    final matchingLocal = _userRecipes.where((r) {
      final hay = '${r.title} ${r.category} ${r.tags.join(' ')}'.toLowerCase();
      if (category.strictKeywords.isNotEmpty) {
        return category.strictKeywords.any((kw) => hay.contains(kw.toLowerCase()));
      }
      return category.mealDbCategory != null &&
          r.category.toLowerCase() == category.mealDbCategory!.toLowerCase();
    }).toList();

    final seen = <String>{};
    final merged = <Recipe>[];
    for (final r in [...matchingLocal, ...apiList]) {
      if (seen.add(r.id)) merged.add(r);
    }
    for (final r in merged) {
      _sessionRecipes[r.id] = r;
    }
    unawaited(LarderImageCache.prewarmUrls(merged.map((r) => r.imageUrl)));
    return merged;
  }

  Future<Recipe?> fetchSurpriseRecipe() async {
    final random = await _api.fetchRandomRecipe();
    if (random != null) {
      _sessionRecipes[random.id] = random;
      unawaited(LarderImageCache.prewarmUrls([random.imageUrl]));
      return random;
    }
    if (allRecipes.isEmpty) return null;
    final idx = DateTime.now().millisecondsSinceEpoch % allRecipes.length;
    return allRecipes[idx];
  }

  void registerRecipe(Recipe recipe) {
    _sessionRecipes[recipe.id] = recipe;
  }

  Future<void> _persistRecipeReference(String recipeId, {Recipe? recipe}) async {
    final resolved = recipe ?? findRecipeById(recipeId);
    if (resolved != null) {
      _sessionRecipes[resolved.id] = resolved;
      _cachedRecipes[resolved.id] = resolved;
      await _storage.saveCachedRecipes(_cachedRecipes);
    }
  }

  Future<void> _hydrateMissingReferencedRecipes() async {
    final neededIds = <String>{
      ..._savedRecipeIds,
      ..._mealPlans.map((e) => e.recipeId),
      for (final b in _cookbooks) ...b.recipeIds,
    };
    bool changed = false;
    for (final id in neededIds) {
      if (findRecipeById(id) == null) {
        final fetched = await _api.fetchRecipeById(id);
        if (fetched != null) {
          _sessionRecipes[fetched.id] = fetched;
          _cachedRecipes[fetched.id] = fetched;
          changed = true;
        }
      }
    }
    if (changed) {
      await _storage.saveCachedRecipes(_cachedRecipes);
      _syncGroceriesFromMealPlan();
      unawaited(_syncRemindersAndWidget());
      notifyListeners();
    }
  }

  Future<List<Recipe>> resolveRecipesForIds(List<String> ids) async {
    final result = <Recipe>[];
    bool changed = false;
    for (final id in ids) {
      var found = findRecipeById(id);
      if (found == null) {
        found = await _api.fetchRecipeById(id);
        if (found != null) {
          _sessionRecipes[found.id] = found;
          _cachedRecipes[found.id] = found;
          changed = true;
        }
      }
      if (found != null) result.add(found);
    }
    if (changed) {
      await _storage.saveCachedRecipes(_cachedRecipes);
      notifyListeners();
    }
    return result;
  }

  Recipe? findRecipeById(String id) {
    for (final r in allRecipes) {
      if (r.id == id) return r;
    }
    if (_sessionRecipes.containsKey(id)) return _sessionRecipes[id];
    if (_cachedRecipes.containsKey(id)) return _cachedRecipes[id];
    for (final r in _searchResults) {
      if (r.id == id) return r;
    }
    return null;
  }

  PantryMatchResult matchForRecipe(Recipe recipe) {
    if (recipe.ingredients.isEmpty) {
      return const PantryMatchResult(
        matchedCount: 0,
        totalCount: 0,
        missingIngredients: [],
      );
    }

    final normalizedPantry = _pantryItems
        .map((e) => e.toLowerCase().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    int matched = 0;
    final missing = <String>[];

    for (final ing in recipe.ingredients) {
      final ingLower = ing.name.toLowerCase();
      final isPresent = normalizedPantry.any((p) {
        if (ingLower.contains(p) || p.contains(ingLower)) return true;
        final pWords = p.split(RegExp(r'\s+')).where((w) => w.length > 2);
        return pWords.any((w) => ingLower.contains(w));
      });
      if (isPresent) {
        matched++;
      } else {
        missing.add(ing.name);
      }
    }

    return PantryMatchResult(
      matchedCount: matched,
      totalCount: recipe.ingredients.length,
      missingIngredients: missing,
    );
  }

  bool isIngredientInPantry(String ingredientName) {
    if (_pantryItems.isEmpty) return false;
    final ingLower = ingredientName.toLowerCase();
    return _pantryItems.any((item) {
      final p = item.toLowerCase().trim();
      if (p.isEmpty) return false;
      if (ingLower.contains(p) || p.contains(ingLower)) return true;
      final pWords = p.split(RegExp(r'\s+')).where((w) => w.length > 2);
      return pWords.any((w) => ingLower.contains(w));
    });
  }

  Future<void> setLanguage(String code) async {
    _locale = Locale(code);
    await _storage.saveLanguageCode(code);
    notifyListeners();
  }

  Future<void> updateProfile(UserProfile updated) async {
    _profile = updated;
    await _storage.saveProfile(updated);
    notifyListeners();
  }

  Future<void> toggleDietaryPreference(String pref) async {
    final current = List<String>.from(_profile.dietaryPreferences);
    if (current.contains(pref)) {
      current.remove(pref);
    } else {
      current.add(pref);
    }
    await updateProfile(_profile.copyWith(dietaryPreferences: current));
  }

  Future<void> addPantryItem(String name) async {
    final cleaned = name.trim();
    if (cleaned.isEmpty) return;
    final exists = _pantryItems.any((e) => e.toLowerCase() == cleaned.toLowerCase());
    if (exists) return;
    _pantryItems = [..._pantryItems, cleaned];
    await _storage.savePantry(_pantryItems);
    _syncGroceriesFromMealPlan();
    notifyListeners();
  }

  Future<void> removePantryItem(String name) async {
    _pantryItems = _pantryItems.where((e) => e != name).toList();
    await _storage.savePantry(_pantryItems);
    _syncGroceriesFromMealPlan();
    notifyListeners();
  }

  bool isRecipeSaved(String recipeId) => _savedRecipeIds.contains(recipeId);

  Future<void> toggleSaveRecipe(String recipeId, {Recipe? recipe}) async {
    if (_savedRecipeIds.contains(recipeId)) {
      _savedRecipeIds = _savedRecipeIds.where((id) => id != recipeId).toList();
    } else {
      _savedRecipeIds = [recipeId, ..._savedRecipeIds];
      await _persistRecipeReference(recipeId, recipe: recipe);
    }
    await _storage.saveSavedRecipeIds(_savedRecipeIds);
    notifyListeners();
  }

  Future<void> createUserRecipe({
    required String title,
    required int prepMinutes,
    required int servings,
    required List<RecipeIngredient> ingredients,
    required List<RecipeStep> steps,
    String? localImagePath,
    String? shareCookbookId,
  }) async {
    final recipe = Recipe(
      id: 'local_${_uuid.v4()}',
      title: title.trim(),
      description:
          'Homemade recipe saved to your kitchen with ${ingredients.length} fresh ingredients.',
      imageUrl: '',
      localImagePath: localImagePath,
      prepMinutes: prepMinutes,
      difficulty: prepMinutes <= 20 ? 'Easy' : 'Medium',
      calories: 360,
      defaultServings: servings,
      category: 'My Kitchen',
      area: 'Homemade',
      tags: prepMinutes <= 30 ? const ['Under 30 min'] : const [],
      ingredients: ingredients,
      steps: steps.isNotEmpty
          ? steps
          : const [
              RecipeStep(
                stepNumber: 1,
                title: 'Prepare and cook',
                instruction: 'Combine all ingredients and cook until tender and golden.',
                durationSeconds: 300,
              ),
            ],
      isUserCreated: true,
      createdAt: DateTime.now(),
    );

    _userRecipes = [recipe, ..._userRecipes];
    await _storage.saveUserRecipes(_userRecipes);

    if (!_savedRecipeIds.contains(recipe.id)) {
      _savedRecipeIds = [recipe.id, ..._savedRecipeIds];
      await _storage.saveSavedRecipeIds(_savedRecipeIds);
    }

    if (shareCookbookId != null) {
      await addRecipeToCookbook(shareCookbookId, recipe.id);
    }
    notifyListeners();
  }

  Future<void> createCookbook(String title, {bool isPrivate = true}) async {
    final book = Cookbook(
      id: 'cb_${_uuid.v4()}',
      title: title.trim(),
      subtitle: isPrivate ? 'Personal picks' : 'Shared table',
      recipeIds: const [],
      sharedFriendsCount: isPrivate ? 0 : 2,
      isPrivate: isPrivate,
    );
    _cookbooks = [..._cookbooks, book];
    await _storage.saveCookbooks(_cookbooks);
    notifyListeners();
  }

  Future<void> addRecipeToCookbook(String cookbookId, String recipeId, {Recipe? recipe}) async {
    await _persistRecipeReference(recipeId, recipe: recipe);
    _cookbooks = _cookbooks.map((book) {
      if (book.id != cookbookId) return book;
      if (book.recipeIds.contains(recipeId)) return book;
      return book.copyWith(recipeIds: [recipeId, ...book.recipeIds]);
    }).toList();
    await _storage.saveCookbooks(_cookbooks);
    notifyListeners();
  }

  Future<void> addMealPlan({
    required String dateIso,
    required String mealType,
    required String recipeId,
    int servings = 4,
    Recipe? recipe,
  }) async {
    await _persistRecipeReference(recipeId, recipe: recipe);
    final entry = MealPlanEntry(
      id: 'mp_${_uuid.v4()}',
      dateIso: dateIso,
      mealType: mealType,
      recipeId: recipeId,
      servings: servings,
    );
    _mealPlans = [..._mealPlans, entry];
    _mealPlans.sort((a, b) => a.dateIso.compareTo(b.dateIso));
    await _storage.saveMealPlans(_mealPlans);
    _syncGroceriesFromMealPlan();
    await _storage.saveGroceries(_groceries);
    await MealReminderService.instance.requestPermissions();
    await _syncRemindersAndWidget();
    notifyListeners();
  }

  Future<void> removeMealPlan(String entryId) async {
    _mealPlans = _mealPlans.where((e) => e.id != entryId).toList();
    await _storage.saveMealPlans(_mealPlans);
    _syncGroceriesFromMealPlan();
    await _storage.saveGroceries(_groceries);
    await _syncRemindersAndWidget();
    notifyListeners();
  }

  Future<void> toggleGroceryItem(String itemId) async {
    _groceries = _groceries
        .map((g) => g.id == itemId ? g.copyWith(isChecked: !g.isChecked) : g)
        .toList();
    await _storage.saveGroceries(_groceries);
    notifyListeners();
  }

  Future<void> addManualGroceryItem(String name) async {
    final cleaned = name.trim();
    if (cleaned.isEmpty) return;
    _groceries = [
      GroceryItem(
        id: 'gr_${_uuid.v4()}',
        name: cleaned,
        measure: '1',
        recipeTitle: 'Custom',
      ),
      ..._groceries,
    ];
    await _storage.saveGroceries(_groceries);
    notifyListeners();
  }

  void _syncGroceriesFromMealPlan() {
    final checkedByName = {
      for (final g in _groceries) g.name.toLowerCase(): g.isChecked,
    };
    final manualItems = _groceries.where((g) => g.recipeTitle == 'Custom').toList();

    final generated = <GroceryItem>[];
    final seenNames = <String>{};

    for (final plan in _mealPlans) {
      final recipe = findRecipeById(plan.recipeId);
      if (recipe == null) continue;
      for (final ing in recipe.ingredients) {
        if (isIngredientInPantry(ing.name)) continue;
        final key = ing.name.toLowerCase();
        if (seenNames.add(key)) {
          generated.add(GroceryItem(
            id: 'gr_$key',
            name: ing.name,
            measure: ing.formattedMeasure(
              recipe.defaultServings,
              plan.servings,
              _profile.metricMeasurements,
            ),
            isChecked: checkedByName[key] ?? false,
            recipeTitle: recipe.title,
          ));
        }
      }
    }

    _groceries = [...generated, ...manualItems];
  }

  Future<void> _syncRemindersAndWidget() async {
    await MealReminderService.instance.syncMealPlanReminders(
      entries: _mealPlans,
      resolveRecipe: findRecipeById,
    );
    await MealWidgetService.instance.syncMealPlans(
      entries: _mealPlans,
      resolveRecipe: findRecipeById,
    );
  }

  Future<void> activatePremiumDemo() async {
    _isPremiumDemo = true;
    await _storage.savePremiumDemo(true);
    notifyListeners();
  }

  Future<void> signOutAndReset() async {
    await _storage.resetAll();
    _profile = const UserProfile(onboardingCompleted: false);
    _userRecipes = [];
    _pantryItems = [];
    _savedRecipeIds = [];
    _cookbooks = [];
    _mealPlans = [];
    _groceries = [];
    _cachedRecipes = {};
    _sessionRecipes.clear();
    _isPremiumDemo = false;
    await MealReminderService.instance.cancelAll();
    await MealWidgetService.instance.syncMealPlans(entries: const [], resolveRecipe: findRecipeById);
    notifyListeners();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
