import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/recipe_models.dart';

class RecipeApiService {
  static const String _mealDbBase = 'https://www.themealdb.com/api/json/v1/1';
  static const String _dummyJsonBase = 'https://dummyjson.com/recipes';
  static const Duration _timeout = Duration(seconds: 15);
  static const Map<String, String> _headers = {
    'Accept': 'application/json',
    'User-Agent': 'LarderApp/2.4',
  };

  /// Both free public APIs are read-only; user recipes are persisted locally on phone.
  bool get supportsRemoteSubmission => false;

  Future<List<Recipe>> fetchInitialRecipes() async {
    final results = await Future.wait([
      _fetchDummyJsonList('$_dummyJsonBase?limit=30'),
      _fetchMealDbUrl('$_mealDbBase/search.php?f=c'),
      _fetchMealDbUrl('$_mealDbBase/search.php?f=p'),
      _fetchMealDbUrl('$_mealDbBase/search.php?f=s'),
    ]);

    final combined = <Recipe>[];
    final seenIds = <String>{};

    // Interleave DummyJSON & TheMealDB results for rich variety
    final maxLen = results.fold<int>(0, (m, list) => list.length > m ? list.length : m);
    for (int i = 0; i < maxLen; i++) {
      for (final list in results) {
        if (i < list.length) {
          final r = list[i];
          if (seenIds.add(r.id)) {
            combined.add(r);
          }
        }
      }
    }

    if (combined.isEmpty) {
      throw Exception('Unable to load recipes. Please check your internet connection.');
    }
    return combined;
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
