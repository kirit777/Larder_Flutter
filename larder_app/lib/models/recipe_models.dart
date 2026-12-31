class RecipeIngredient {
  final String name;
  final String measure;

  const RecipeIngredient({
    required this.name,
    required this.measure,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'measure': measure,
      };

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    return RecipeIngredient(
      name: (json['name'] ?? '').toString(),
      measure: (json['measure'] ?? '').toString(),
    );
  }

  String formattedMeasure(int baseServings, int targetServings, bool metric) {
    if (measure.trim().isEmpty) return '';
    final ratio = baseServings <= 0 ? 1.0 : targetServings / baseServings;
    final regex = RegExp(r'^(\d+(?:\.\d+)?|\d+\/\d+)\s*(.*)$');
    final match = regex.firstMatch(measure.trim());
    if (match == null) return measure;

    final numStr = match.group(1)!;
    final rest = match.group(2)?.trim() ?? '';
    double value;
    if (numStr.contains('/')) {
      final parts = numStr.split('/');
      value = (double.tryParse(parts[0]) ?? 1) / (double.tryParse(parts[1]) ?? 1);
    } else {
      value = double.tryParse(numStr) ?? 1;
    }

    double scaled = value * ratio;
    String unit = rest;

    if (metric) {
      final lower = unit.toLowerCase();
      if (lower.startsWith('cup')) {
        scaled = scaled * 240;
        unit = 'ml';
      } else if (lower.startsWith('tbsp') || lower.startsWith('tablespoon')) {
        scaled = scaled * 15;
        unit = 'ml';
      } else if (lower.startsWith('tsp') || lower.startsWith('teaspoon')) {
        scaled = scaled * 5;
        unit = 'ml';
      } else if (lower.startsWith('oz') || lower.startsWith('ounce')) {
        scaled = scaled * 28.35;
        unit = 'g';
      } else if (lower.startsWith('lb') || lower.startsWith('pound')) {
        scaled = scaled * 453.6;
        unit = 'g';
      }
    }

    final formattedNum = (scaled - scaled.roundToDouble()).abs() < 0.05
        ? scaled.round().toString()
        : scaled.toStringAsFixed(1);

    return unit.isEmpty ? formattedNum : '$formattedNum $unit';
  }
}

class RecipeStep {
  final int stepNumber;
  final String title;
  final String instruction;
  final int durationSeconds;
  final List<String> ingredientsUsed;

  const RecipeStep({
    required this.stepNumber,
    required this.title,
    required this.instruction,
    this.durationSeconds = 0,
    this.ingredientsUsed = const [],
  });

  Map<String, dynamic> toJson() => {
        'stepNumber': stepNumber,
        'title': title,
        'instruction': instruction,
        'durationSeconds': durationSeconds,
        'ingredientsUsed': ingredientsUsed,
      };

  factory RecipeStep.fromJson(Map<String, dynamic> json) {
    return RecipeStep(
      stepNumber: (json['stepNumber'] as num?)?.toInt() ?? 1,
      title: (json['title'] ?? '').toString(),
      instruction: (json['instruction'] ?? '').toString(),
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      ingredientsUsed: (json['ingredientsUsed'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class Recipe {
  final String id;
  final String title;
  final String description;
  final String imageUrl;
  final String? localImagePath;
  final int prepMinutes;
  final String difficulty;
  final int calories;
  final int defaultServings;
  final String category;
  final String area;
  final List<String> tags;
  final List<RecipeIngredient> ingredients;
  final List<RecipeStep> steps;
  final bool isUserCreated;
  final DateTime createdAt;

  const Recipe({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    this.localImagePath,
    required this.prepMinutes,
    required this.difficulty,
    required this.calories,
    required this.defaultServings,
    required this.category,
    required this.area,
    this.tags = const [],
    required this.ingredients,
    required this.steps,
    this.isUserCreated = false,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'imageUrl': imageUrl,
        'localImagePath': localImagePath,
        'prepMinutes': prepMinutes,
        'difficulty': difficulty,
        'calories': calories,
        'defaultServings': defaultServings,
        'category': category,
        'area': area,
        'tags': tags,
        'ingredients': ingredients.map((e) => e.toJson()).toList(),
        'steps': steps.map((e) => e.toJson()).toList(),
        'isUserCreated': isUserCreated,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      id: json['id'].toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      localImagePath: json['localImagePath']?.toString(),
      prepMinutes: (json['prepMinutes'] as num?)?.toInt() ?? 25,
      difficulty: (json['difficulty'] ?? 'Easy').toString(),
      calories: (json['calories'] as num?)?.toInt() ?? 420,
      defaultServings: (json['defaultServings'] as num?)?.toInt() ?? 4,
      category: (json['category'] ?? 'Seasonal').toString(),
      area: (json['area'] ?? 'Home Kitchen').toString(),
      tags: (json['tags'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      ingredients: (json['ingredients'] as List<dynamic>? ?? [])
          .map((e) => RecipeIngredient.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      steps: (json['steps'] as List<dynamic>? ?? [])
          .map((e) => RecipeStep.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      isUserCreated: json['isUserCreated'] == true,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  factory Recipe.fromMealDbJson(Map<String, dynamic> json) {
    final ingredients = <RecipeIngredient>[];
    for (int i = 1; i <= 20; i++) {
      final name = (json['strIngredient$i'] ?? '').toString().trim();
      final measure = (json['strMeasure$i'] ?? '').toString().trim();
      if (name.isNotEmpty) {
        ingredients.add(RecipeIngredient(name: name, measure: measure));
      }
    }

    final rawInstructions = (json['strInstructions'] ?? '').toString().trim();
    final splitParts = rawInstructions
        .split(RegExp(r'\r?\n+'))
        .map((s) => s.trim())
        .where((s) => s.length > 10)
        .toList();

    final normalizedBlocks = splitParts.length >= 2
        ? splitParts
        : rawInstructions
            .split(RegExp(r'(?<=[.!?])\s+'))
            .where((s) => s.trim().length > 12)
            .toList();

    final steps = <RecipeStep>[];
    final maxSteps = normalizedBlocks.isEmpty ? 1 : normalizedBlocks.length.clamp(1, 8);
    for (int i = 0; i < maxSteps; i++) {
      final text = normalizedBlocks.isEmpty
          ? 'Prepare ingredients and cook gently until tender and aromatic.'
          : normalizedBlocks[i];
      final timerMatch = RegExp(r'(\d+)\s*(?:min|minute|minutes|mins)', caseSensitive: false)
          .firstMatch(text);
      final durationSec = timerMatch != null
          ? (int.tryParse(timerMatch.group(1)!) ?? 5) * 60
          : (i == maxSteps - 1 ? 300 : 180);

      final matchedIngs = ingredients
          .where((ing) => text.toLowerCase().contains(ing.name.toLowerCase().split(' ').last))
          .take(3)
          .map((ing) => '${ing.measure} ${ing.name}'.trim())
          .toList();

      final words = text.split(' ').take(4).join(' ').replaceAll(RegExp(r'[^\w\s]'), '');
      steps.add(RecipeStep(
        stepNumber: i + 1,
        title: words.isEmpty ? 'Step ${i + 1}' : words,
        instruction: text,
        durationSeconds: durationSec,
        ingredientsUsed: matchedIngs.isNotEmpty
            ? matchedIngs
            : ingredients.take(2).map((e) => '${e.measure} ${e.name}'.trim()).toList(),
      ));
    }

    final idStr = (json['idMeal'] ?? '').toString();
    final hash = idStr.codeUnits.fold<int>(0, (a, b) => a + b);
    final prepMins = 15 + (hash % 35);
    final cals = 290 + (hash % 280);
    final difficulty = prepMins <= 22 ? 'Easy' : (prepMins <= 38 ? 'Medium' : 'Chef');
    final category = (json['strCategory'] ?? 'Everyday').toString();
    final area = (json['strArea'] ?? 'Global').toString();
    final rawTags = (json['strTags'] ?? '').toString();
    final tags = rawTags
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (category.toLowerCase() == 'vegetarian' && !tags.contains('Vegetarian')) {
      tags.add('Vegetarian');
    }
    if (prepMins <= 25 && !tags.contains('Under 30 min')) {
      tags.add('Under 30 min');
    }

    return Recipe(
      id: 'mdb_$idStr',
      title: (json['strMeal'] ?? 'Seasonal Dish').toString().trim(),
      description:
          '$area $category recipe crafted with ${ingredients.take(3).map((e) => e.name.toLowerCase()).join(', ')}.',
      imageUrl: (json['strMealThumb'] ?? '').toString(),
      prepMinutes: prepMins,
      difficulty: difficulty,
      calories: cals,
      defaultServings: 4,
      category: category,
      area: area,
      tags: tags,
      ingredients: ingredients,
      steps: steps,
      isUserCreated: false,
      createdAt: DateTime.now(),
    );
  }

  factory Recipe.fromDummyJson(Map<String, dynamic> json) {
    final rawIngredients = (json['ingredients'] as List<dynamic>? ?? [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final ingredients = rawIngredients.map((line) {
      final match = RegExp(
        r'^(\d+(?:[\./]\d+)?\s*(?:cups?|tbsp|tsp|oz|g|kg|ml|l|cloves?|sprigs?|slices?|packs?|pinch(?:es)?|whole|cans?|pieces?)?)\s+(.+)$',
        caseSensitive: false,
      ).firstMatch(line);
      if (match != null) {
        return RecipeIngredient(
          measure: match.group(1)!.trim(),
          name: match.group(2)!.trim(),
        );
      }
      return RecipeIngredient(name: line, measure: '');
    }).toList();

    final rawSteps = (json['instructions'] as List<dynamic>? ?? [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final steps = <RecipeStep>[];
    for (int i = 0; i < rawSteps.length; i++) {
      final text = rawSteps[i];
      final timerMatch = RegExp(r'(\d+)\s*(?:min|minute|minutes|mins)', caseSensitive: false)
          .firstMatch(text);
      final durationSec = timerMatch != null
          ? (int.tryParse(timerMatch.group(1)!) ?? 5) * 60
          : 180;
      final matchedIngs = ingredients
          .where((ing) => text.toLowerCase().contains(ing.name.toLowerCase().split(' ').last))
          .take(3)
          .map((ing) => '${ing.measure} ${ing.name}'.trim())
          .toList();
      final words = text.split(' ').take(4).join(' ').replaceAll(RegExp(r'[^\w\s]'), '');
      steps.add(RecipeStep(
        stepNumber: i + 1,
        title: words.isEmpty ? 'Step ${i + 1}' : words,
        instruction: text,
        durationSeconds: durationSec,
        ingredientsUsed: matchedIngs.isNotEmpty
            ? matchedIngs
            : ingredients.take(2).map((e) => '${e.measure} ${e.name}'.trim()).toList(),
      ));
    }

    final prep = (json['prepTimeMinutes'] as num?)?.toInt() ?? 15;
    final cook = (json['cookTimeMinutes'] as num?)?.toInt() ?? 15;
    final totalMins = (prep + cook) > 0 ? (prep + cook) : 25;
    final mealTypes =
        (json['mealType'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
    final tags =
        (json['tags'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
    if (totalMins <= 30 && !tags.contains('Under 30 min')) {
      tags.add('Under 30 min');
    }

    return Recipe(
      id: 'dj_${json['id']}',
      title: (json['name'] ?? 'Recipe').toString().trim(),
      description:
          '${json['cuisine'] ?? 'International'} dish with ${ingredients.take(3).map((e) => e.name.toLowerCase()).join(', ')}.',
      imageUrl: (json['image'] ?? '').toString(),
      prepMinutes: totalMins,
      difficulty: (json['difficulty'] ?? 'Easy').toString(),
      calories: (json['caloriesPerServing'] as num?)?.toInt() ?? 380,
      defaultServings: (json['servings'] as num?)?.toInt() ?? 4,
      category: mealTypes.isNotEmpty ? mealTypes.first : 'Main',
      area: (json['cuisine'] ?? 'Global').toString(),
      tags: tags,
      ingredients: ingredients,
      steps: steps,
      isUserCreated: false,
      createdAt: DateTime.now(),
    );
  }

  factory Recipe.fromCocktailDbJson(Map<String, dynamic> json) {
    final ingredients = <RecipeIngredient>[];
    for (int i = 1; i <= 15; i++) {
      final name = (json['strIngredient$i'] ?? '').toString().trim();
      final measure = (json['strMeasure$i'] ?? '').toString().trim();
      if (name.isNotEmpty) {
        ingredients.add(RecipeIngredient(name: name, measure: measure));
      }
    }

    final rawInstructions = (json['strInstructions'] ?? '').toString().trim();
    final sentences = rawInstructions
        .split(RegExp(r'(?<=[.!?])\s+|\r?\n+'))
        .map((s) => s.trim())
        .where((s) => s.length > 6)
        .toList();

    final steps = <RecipeStep>[];
    final count = sentences.isEmpty ? 1 : sentences.length.clamp(1, 6);
    for (int i = 0; i < count; i++) {
      final text = sentences.isEmpty
          ? 'Blend all ingredients together until smooth, creamy, and chilled. Serve immediately.'
          : sentences[i];
      steps.add(RecipeStep(
        stepNumber: i + 1,
        title: i == 0 ? 'Blend ingredients' : 'Step ${i + 1}',
        instruction: text,
        durationSeconds: 60,
        ingredientsUsed: i == 0
            ? ingredients.take(3).map((e) => '${e.measure} ${e.name}'.trim()).toList()
            : const [],
      ));
    }

    final idStr = (json['idDrink'] ?? '').toString();
    final hash = idStr.codeUnits.fold<int>(0, (a, b) => a + b);

    return Recipe(
      id: 'cdb_$idStr',
      title: (json['strDrink'] ?? 'Creamy Shake').toString().trim(),
      description:
          'Refreshing non-alcoholic shake crafted with ${ingredients.take(3).map((e) => e.name.toLowerCase()).join(', ')}.',
      imageUrl: (json['strDrinkThumb'] ?? '').toString(),
      prepMinutes: 5 + (hash % 6),
      difficulty: 'Easy',
      calories: 210 + (hash % 150),
      defaultServings: 2,
      category: 'Milkshakes',
      area: 'Cafe',
      tags: const ['Milkshakes', 'Under 30 min'],
      ingredients: ingredients,
      steps: steps,
      isUserCreated: false,
      createdAt: DateTime.now(),
    );
  }
}

class UserProfile {
  final String name;
  final String username;
  final String? avatarPath;
  final String comfortLevel;
  final List<String> dietaryPreferences;
  final bool handsFreeVoice;
  final bool keepScreenAwake;
  final bool metricMeasurements;
  final bool onboardingCompleted;

  const UserProfile({
    this.name = '',
    this.username = '',
    this.avatarPath,
    this.comfortLevel = 'Everyday',
    this.dietaryPreferences = const [],
    this.handsFreeVoice = true,
    this.keepScreenAwake = true,
    this.metricMeasurements = false,
    this.onboardingCompleted = false,
  });

  UserProfile copyWith({
    String? name,
    String? username,
    String? avatarPath,
    String? comfortLevel,
    List<String>? dietaryPreferences,
    bool? handsFreeVoice,
    bool? keepScreenAwake,
    bool? metricMeasurements,
    bool? onboardingCompleted,
  }) {
    return UserProfile(
      name: name ?? this.name,
      username: username ?? this.username,
      avatarPath: avatarPath ?? this.avatarPath,
      comfortLevel: comfortLevel ?? this.comfortLevel,
      dietaryPreferences: dietaryPreferences ?? this.dietaryPreferences,
      handsFreeVoice: handsFreeVoice ?? this.handsFreeVoice,
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      metricMeasurements: metricMeasurements ?? this.metricMeasurements,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'username': username,
        'avatarPath': avatarPath,
        'comfortLevel': comfortLevel,
        'dietaryPreferences': dietaryPreferences,
        'handsFreeVoice': handsFreeVoice,
        'keepScreenAwake': keepScreenAwake,
        'metricMeasurements': metricMeasurements,
        'onboardingCompleted': onboardingCompleted,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      name: (json['name'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      avatarPath: json['avatarPath']?.toString(),
      comfortLevel: (json['comfortLevel'] ?? 'Everyday').toString(),
      dietaryPreferences: (json['dietaryPreferences'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      handsFreeVoice: json['handsFreeVoice'] != false,
      keepScreenAwake: json['keepScreenAwake'] != false,
      metricMeasurements: json['metricMeasurements'] == true,
      onboardingCompleted: json['onboardingCompleted'] == true,
    );
  }
}

class Cookbook {
  final String id;
  final String title;
  final String subtitle;
  final List<String> recipeIds;
  final int sharedFriendsCount;
  final bool isPrivate;

  const Cookbook({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.recipeIds,
    this.sharedFriendsCount = 0,
    this.isPrivate = true,
  });

  Cookbook copyWith({
    String? title,
    String? subtitle,
    List<String>? recipeIds,
    int? sharedFriendsCount,
    bool? isPrivate,
  }) {
    return Cookbook(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      recipeIds: recipeIds ?? this.recipeIds,
      sharedFriendsCount: sharedFriendsCount ?? this.sharedFriendsCount,
      isPrivate: isPrivate ?? this.isPrivate,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'recipeIds': recipeIds,
        'sharedFriendsCount': sharedFriendsCount,
        'isPrivate': isPrivate,
      };

  factory Cookbook.fromJson(Map<String, dynamic> json) {
    return Cookbook(
      id: json['id'].toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      recipeIds: (json['recipeIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      sharedFriendsCount: (json['sharedFriendsCount'] as num?)?.toInt() ?? 0,
      isPrivate: json['isPrivate'] != false,
    );
  }
}

class MealPlanEntry {
  final String id;
  final String dateIso;
  final String mealType;
  final String recipeId;
  final int servings;

  const MealPlanEntry({
    required this.id,
    required this.dateIso,
    required this.mealType,
    required this.recipeId,
    this.servings = 4,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateIso': dateIso,
        'mealType': mealType,
        'recipeId': recipeId,
        'servings': servings,
      };

  factory MealPlanEntry.fromJson(Map<String, dynamic> json) {
    return MealPlanEntry(
      id: json['id'].toString(),
      dateIso: (json['dateIso'] ?? '').toString(),
      mealType: (json['mealType'] ?? 'Dinner').toString(),
      recipeId: json['recipeId'].toString(),
      servings: (json['servings'] as num?)?.toInt() ?? 4,
    );
  }
}

class GroceryItem {
  final String id;
  final String name;
  final String measure;
  final bool isChecked;
  final String recipeTitle;

  const GroceryItem({
    required this.id,
    required this.name,
    required this.measure,
    this.isChecked = false,
    this.recipeTitle = '',
  });

  GroceryItem copyWith({bool? isChecked}) => GroceryItem(
        id: id,
        name: name,
        measure: measure,
        isChecked: isChecked ?? this.isChecked,
        recipeTitle: recipeTitle,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'measure': measure,
        'isChecked': isChecked,
        'recipeTitle': recipeTitle,
      };

  factory GroceryItem.fromJson(Map<String, dynamic> json) {
    return GroceryItem(
      id: json['id'].toString(),
      name: (json['name'] ?? '').toString(),
      measure: (json['measure'] ?? '').toString(),
      isChecked: json['isChecked'] == true,
      recipeTitle: (json['recipeTitle'] ?? '').toString(),
    );
  }
}
