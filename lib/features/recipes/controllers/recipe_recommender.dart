import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../user/models/user_model.dart';
import '../models/recipe_model.dart';

class RecipeRecommenderService {
  /// Filtra y devuelve las 5 mejores recetas semanales basadas en el perfil nutricional.
  List<RecipeModel> getRecommendedRecipes(UserModel user, List<RecipeModel> availableRecipes) {
    final profile = user.nutritionalProfile;

    // 1. Filtrar recetas por alergias (ejemplo básico: match exacto de ingredientes en minúscula)
    var filteredRecipes = availableRecipes.where((recipe) {
      bool hasAllergy = recipe.ingredients.any((ingredient) {
        return profile.allergies.map((a) => a.toLowerCase()).contains(ingredient.toLowerCase());
      });
      // Descartamos las recetas que contienen algún alérgeno del usuario
      return !hasAllergy;
    }).toList();

    // 2. Ranquear las recetas filtradas
    // Damos prioridad a aquellas que coincidan con el tipo de dieta y se acerquen a las calorías
    filteredRecipes.sort((a, b) {
      int scoreA = _calculateScore(a, profile);
      int scoreB = _calculateScore(b, profile);
      // Orden descendente por score
      return scoreB.compareTo(scoreA);
    });

    // 3. Devolver el top 5
    return filteredRecipes.take(5).toList();
  }

  int _calculateScore(RecipeModel recipe, NutritionalProfile profile) {
    int score = 0;
    
    // Sumar puntos si concuerda con el tipo de dieta especificado
    if (recipe.nutritionTags.map((t) => t.toLowerCase()).contains(profile.dietType.toLowerCase())) {
      score += 10;
    }

    // Penalización menor si la diferencia de calorías es alta (simplificado)
    int calorieDifference = (recipe.caloriesPerPortion - profile.targetCalories).abs();
    if (calorieDifference < 200) {
      score += 5; // Cerca del target
    } else if (calorieDifference > 500) {
      score -= 2; // Demasiado lejos
    }

    return score;
  }
}

// Provider para inyectar este servicio en cualquier parte de la app con Riverpod
final recipeRecommenderProvider = Provider<RecipeRecommenderService>((ref) {
  return RecipeRecommenderService();
});
