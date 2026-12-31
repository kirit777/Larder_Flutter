import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/catalog_models.dart';
import '../models/recipe_models.dart';

class RecipeApiService {
  static const String _mealDbBase = 'https://www.themealdb.com/api/json/v1/1';
  static const String _dummyJsonBase = 'https://dummyjson.com/recipes';
  static const String _cocktailDbBase = 'https://www.thecocktaildb.com/api/json/v1/1';
  static const Duration _timeout = Duration(seconds: 15);
  static const Map<String, String> _headers = {
    'Accept': 'application/json',
    'User-Agent': 'LarderApp/2.4',
  };

  static const List<String> _mealDbLetters = [
    'c', 'p', 's', 'b', 'm', 'a', 'd', 'f', 'g', 'k', 'l', 'r', 't', 'v', 'w',
  ];

  final List<Recipe> _overflowBuffer = [];
  int _dummySkip = 0;
  bool _dummyExhausted = false;
  int _letterIndex = 0;

  // In-memory session cache so revisiting Cuisines/Categories is instant
  final Map<String, List<Recipe>> _cuisineCache = {};
  final Map<String, List<Recipe>> _categoryCache = {};

  /// All free public APIs are read-only; user recipes are persisted locally on phone.
  bool get supportsRemoteSubmission => false;

  void resetPagination() {
    _overflowBuffer.clear();
    _dummySkip = 0;
    _dummyExhausted = false;
    _letterIndex = 0;
  }

  Future<({List<Recipe> recipes, bool hasMore})> fetchNextPage({
    int pageSize = 20,
    Set<String> excludeIds = const {},
  }) async {
    final batch = <Recipe>[];
    final seen = Set<String>.from(excludeIds);

    void takeFromBuffer() {
      while (_overflowBuffer.isNotEmpty && batch.length < pageSize) {
        final item = _overflowBuffer.removeAt(0);
        if (seen.add(item.id)) {
          batch.add(item);
        }
      }
    }

    takeFromBuffer();

    while (batch.length < pageSize && !_dummyExhausted) {
      final fetched = await _fetchDummyJsonList(
        '$_dummyJsonBase?limit=$pageSize&skip=$_dummySkip',
      );
      if (fetched.isEmpty) {
        _dummyExhausted = true;
        break;
      }
      _dummySkip += fetched.length;
      if (fetched.length < pageSize) {
        _dummyExhausted = true;
      }
      for (final r in fetched) {
        if (batch.length < pageSize) {
          if (seen.add(r.id)) batch.add(r);
        } else {
          _overflowBuffer.add(r);
        }
      }
    }

    while (batch.length < pageSize && _letterIndex < _mealDbLetters.length) {
      final letter = _mealDbLetters[_letterIndex++];
      final fetched = await _fetchMealDbUrl('$_mealDbBase/search.php?f=$letter');
      for (final r in fetched) {
        if (batch.length < pageSize) {
          if (seen.add(r.id)) batch.add(r);
        } else {
          _overflowBuffer.add(r);
        }
      }
    }

    final hasMore = _overflowBuffer.isNotEmpty ||
        !_dummyExhausted ||
        _letterIndex < _mealDbLetters.length;

    if (batch.isEmpty && excludeIds.isEmpty) {
      throw Exception('Unable to load recipes. Please check your internet connection.');
    }

    return (recipes: batch, hasMore: hasMore);
  }

  /// Fetches ONLY dishes belonging strictly to [cuisine].
  Future<List<Recipe>> fetchRecipesByCuisine(
    CuisineItem cuisine, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cuisineCache.containsKey(cuisine.id)) {
      return _cuisineCache[cuisine.id]!;
    }

    final areaLower = cuisine.mealDbArea.toLowerCase();
    final futures = <Future<List<Recipe>>>[
      _fetchMealDbByFilter('a', cuisine.mealDbArea, maxItems: 20),
      ...cuisine.dummyJsonTags.map(
        (tag) => _fetchDummyJsonList(
          '$_dummyJsonBase/tag/${Uri.encodeComponent(tag)}?limit=20',
        ),
      ),
    ];

    final lists = await Future.wait(futures);
    final combined = <Recipe>[];
    final seenTitles = <String>{};

    for (final list in lists) {
      for (final recipe in list) {
        // Strict cuisine check: must match this cuisine's area or tag
        final matchesCuisine = recipe.area.toLowerCase() == areaLower ||
            recipe.tags.any((t) => t.toLowerCase() == areaLower);
        if (!matchesCuisine) continue;

        final normTitle = recipe.title.toLowerCase().trim();
        if (seenTitles.add(normTitle)) {
          combined.add(recipe);
        }
      }
    }

    if (combined.isNotEmpty) {
      _cuisineCache[cuisine.id] = combined;
    }
    return combined;
  }

  /// Fetches ONLY dishes belonging strictly to [category] (Pizzas, Burgers, Milkshakes, etc.).
  Future<List<Recipe>> fetchRecipesByCategory(
    FoodCategoryItem category, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _categoryCache.containsKey(category.id)) {
      return _categoryCache[category.id]!;
    }

    final futures = <Future<List<Recipe>>>[];

    if (category.mealDbCategory != null) {
      futures.add(_fetchMealDbByFilter('c', category.mealDbCategory!, maxItems: 20));
    }
    for (final term in category.mealDbSearchTerms) {
      futures.add(
        _fetchMealDbUrl('$_mealDbBase/search.php?s=${Uri.encodeQueryComponent(term)}'),
      );
    }
    for (final tag in category.dummyJsonTags) {
      futures.add(
        _fetchDummyJsonList(
          '$_dummyJsonBase/tag/${Uri.encodeComponent(tag)}?limit=20',
        ),
      );
    }
    for (final term in category.dummyJsonSearchTerms) {
      futures.add(
        _fetchDummyJsonList(
          '$_dummyJsonBase/search?q=${Uri.encodeQueryComponent(term)}&limit=20',
        ),
      );
    }
    if (category.useNonAlcoholicDrinksApi) {
      futures.add(_fetchNonAlcoholicMilkshakes());
    }

    final lists = await Future.wait(futures);
    final combined = <Recipe>[];
    final seenTitles = <String>{};

    for (final list in lists) {
      for (final recipe in list) {
        if (!_matchesCategoryStrictly(recipe, category)) continue;
        final normTitle = recipe.title.toLowerCase().trim();
        if (seenTitles.add(normTitle)) {
          combined.add(recipe);
        }
      }
    }

    if (combined.isNotEmpty) {
      _categoryCache[category.id] = combined;
    }
    return combined;
  }

  bool _matchesCategoryStrictly(Recipe recipe, FoodCategoryItem category) {
    // If no strict keywords are configured, trust exact API category endpoints
    if (category.strictKeywords.isEmpty) {
      if (category.mealDbCategory != null &&
          recipe.category.toLowerCase() == category.mealDbCategory!.toLowerCase()) {
        return true;
      }
      for (final tag in category.dummyJsonTags) {
        if (recipe.tags.any((t) => t.toLowerCase() == tag.toLowerCase()) ||
            recipe.category.toLowerCase() == tag.toLowerCase()) {
          return true;
        }
      }
      return false;
    }

    final haystack =
        '${recipe.title} ${recipe.category} ${recipe.tags.join(' ')}'.toLowerCase();
    return category.strictKeywords.any((kw) => haystack.contains(kw.toLowerCase()));
  }

  /// Fetches a live random dish for the "Surprise Me" feature.
  Future<Recipe?> fetchRandomRecipe() async {
    try {
      final res = await http
          .get(Uri.parse('$_mealDbBase/random.php'), headers: _headers)
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final meals = data['meals'] as List<dynamic>?;
        if (meals != null && meals.isNotEmpty) {
          return Recipe.fromMealDbJson(Map<String, dynamic>.from(meals.first as Map));
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<Recipe>> searchRecipes(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];
    final encoded = Uri.encodeQueryComponent(trimmed);

    final results = await Future.wait([
      _fetchDummyJsonList('$_dummyJsonBase/search?q=$encoded'),
      _fetchMealDbUrl('$_mealDbBase/search.php?s=$encoded'),
      _searchMealDbByIngredient(encoded),
    ]);

    final combined = <Recipe>[];
    final seenIds = <String>{};
    for (final list in results) {
      for (final r in list) {
        if (seenIds.add(r.id)) {
          combined.add(r);
        }
      }
    }
    return combined;
  }

  Future<List<Recipe>> _fetchMealDbByFilter(
    String filterType,
    String value, {
    int maxItems = 20,
  }) async {
    try {
      final uri = Uri.parse(
        '$_mealDbBase/filter.php?$filterType=${Uri.encodeQueryComponent(value)}',
      );
      final res = await http.get(uri, headers: _headers).timeout(_timeout);
      if (res.statusCode != 200) return [];

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final meals = data['meals'] as List<dynamic>?;
      if (meals == null || meals.isEmpty) return [];

      final ids = meals.take(maxItems).map((m) => m['idMeal'].toString()).toList();
      final detailed = <Recipe>[];

      // Fetch details in small parallel chunks of 6 to stay fast and gentle on the API
      for (int i = 0; i < ids.length; i += 6) {
        final chunk = ids.sublist(i, (i + 6).clamp(0, ids.length));
        final results = await Future.wait(chunk.map(fetchMealDbById));
        detailed.addAll(results.whereType<Recipe>());
      }
      return detailed;
    } catch (_) {
      return [];
    }
  }

  Future<List<Recipe>> _fetchNonAlcoholicMilkshakes() async {
    try {
      final res = await http
          .get(
            Uri.parse('$_cocktailDbBase/filter.php?a=Non_Alcoholic'),
            headers: _headers,
          )
          .timeout(_timeout);
      if (res.statusCode != 200) return [];

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final drinks = data['drinks'] as List<dynamic>?;
      if (drinks == null || drinks.isEmpty) return [];

      const shakeHints = [
        'shake',
        'milk',
        'smoothie',
        'lassi',
        'frapp',
        'banana',
        'chocolate',
        'strawberry',
        'mango',
        'berry',
        'cream',
        'vanilla',
        'sweet',
      ];

      final matchingIds = drinks
          .where((d) {
            final name = (d['strDrink'] ?? '').toString().toLowerCase();
            return shakeHints.any((kw) => name.contains(kw));
          })
          .take(18)
          .map((d) => d['idDrink'].toString())
          .toList();

      final detailed = <Recipe>[];
      for (int i = 0; i < matchingIds.length; i += 6) {
        final chunk = matchingIds.sublist(i, (i + 6).clamp(0, matchingIds.length));
        final results = await Future.wait(chunk.map(_fetchCocktailDbById));
        detailed.addAll(results.whereType<Recipe>());
      }
      return detailed;
    } catch (_) {
      return [];
    }
  }

  Future<Recipe?> _fetchCocktailDbById(String id) async {
    try {
      final uri = Uri.parse('$_cocktailDbBase/lookup.php?i=$id');
      final res = await http.get(uri, headers: _headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final drinks = data['drinks'] as List<dynamic>?;
        if (drinks != null && drinks.isNotEmpty) {
          final map = Map<String, dynamic>.from(drinks.first as Map);
          // Strictly ensure non-alcoholic only
          final alcoholic = (map['strAlcoholic'] ?? '').toString().toLowerCase();
          if (alcoholic != 'non alcoholic') return null;
          return Recipe.fromCocktailDbJson(map);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<Recipe?> fetchRecipeById(String id) async {
    if (id.startsWith('mdb_')) {
      return fetchMealDbById(id);
    }
    if (id.startsWith('dj_')) {
      try {
        final rawId = id.replaceFirst('dj_', '');
        final res = await http
            .get(Uri.parse('$_dummyJsonBase/$rawId'), headers: _headers)
            .timeout(_timeout);
        if (res.statusCode == 200) {
          final map = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
          return Recipe.fromDummyJson(map);
        }
      } catch (_) {}
      return null;
    }
    if (id.startsWith('cdb_')) {
      return _fetchCocktailDbById(id.replaceFirst('cdb_', ''));
    }
    return null;
  }

  Future<Recipe?> fetchMealDbById(String rawId) async {
    try {
      final cleanId = rawId.replaceFirst('mdb_', '');
      final uri = Uri.parse('$_mealDbBase/lookup.php?i=$cleanId');
      final res = await http.get(uri, headers: _headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final meals = data['meals'] as List<dynamic>?;
        if (meals != null && meals.isNotEmpty) {
          return Recipe.fromMealDbJson(Map<String, dynamic>.from(meals.first as Map));
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<Recipe>> _fetchMealDbUrl(String url) async {
    try {
      final res = await http.get(Uri.parse(url), headers: _headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final meals = data['meals'] as List<dynamic>?;
        if (meals != null) {
          return meals
              .map((m) => Recipe.fromMealDbJson(Map<String, dynamic>.from(m as Map)))
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  Future<List<Recipe>> _searchMealDbByIngredient(String encodedQuery) async {
    try {
      final uri = Uri.parse('$_mealDbBase/filter.php?i=$encodedQuery');
      final res = await http.get(uri, headers: _headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final meals = data['meals'] as List<dynamic>?;
        if (meals != null && meals.isNotEmpty) {
          final detailed = await Future.wait(
            meals.take(6).map((m) => fetchMealDbById(m['idMeal'].toString())),
          );
          return detailed.whereType<Recipe>().toList();
        }
      }
    } catch (_) {}
    return [];
  }

  Future<List<Recipe>> _fetchDummyJsonList(String url) async {
    try {
      final res = await http.get(Uri.parse(url), headers: _headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final recipes = data['recipes'] as List<dynamic>?;
        if (recipes != null) {
          return recipes
              .map((r) => Recipe.fromDummyJson(Map<String, dynamic>.from(r as Map)))
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }
}
