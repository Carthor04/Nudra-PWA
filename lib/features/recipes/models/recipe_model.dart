import 'dart:convert';

class RecipeModel {
  final String id;
  final String title;
  final List<String> ingredients;
  final List<String> nutritionTags; // e.g. 'vegan', 'keto', 'high-protein'
  final int portions;
  final int caloriesPerPortion;

  RecipeModel({
    required this.id,
    required this.title,
    required this.ingredients,
    required this.nutritionTags,
    required this.portions,
    required this.caloriesPerPortion,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'ingredients': ingredients,
      'nutritionTags': nutritionTags,
      'portions': portions,
      'caloriesPerPortion': caloriesPerPortion,
    };
  }

  factory RecipeModel.fromMap(Map<String, dynamic> map, String id) {
    return RecipeModel(
      id: id,
      title: map['title'] ?? '',
      ingredients: List<String>.from(map['ingredients'] ?? []),
      nutritionTags: List<String>.from(map['nutritionTags'] ?? []),
      portions: map['portions']?.toInt() ?? 0,
      caloriesPerPortion: map['caloriesPerPortion']?.toInt() ?? 0,
    );
  }

  String toJson() => json.encode(toMap());

  factory RecipeModel.fromJson(String source, String id) => RecipeModel.fromMap(json.decode(source), id);
}
