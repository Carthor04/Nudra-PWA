import 'dart:convert';

class NutritionalProfile {
  final List<String> allergies;
  final String dietType; // e.g. 'vegan', 'keto', 'omnivorous'
  final int targetCalories;

  NutritionalProfile({
    required this.allergies,
    required this.dietType,
    required this.targetCalories,
  });

  Map<String, dynamic> toMap() {
    return {
      'allergies': allergies,
      'dietType': dietType,
      'targetCalories': targetCalories,
    };
  }

  factory NutritionalProfile.fromMap(Map<String, dynamic> map) {
    return NutritionalProfile(
      allergies: List<String>.from(map['allergies'] ?? []),
      dietType: map['dietType'] ?? '',
      targetCalories: map['targetCalories']?.toInt() ?? 0,
    );
  }
}

class UserModel {
  final String id;
  final String name;
  final String email;
  final NutritionalProfile nutritionalProfile;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.nutritionalProfile,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'nutritionalProfile': nutritionalProfile.toMap(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    return UserModel(
      id: id,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      nutritionalProfile: NutritionalProfile.fromMap(map['nutritionalProfile'] ?? {}),
    );
  }

  String toJson() => json.encode(toMap());

  factory UserModel.fromJson(String source, String id) => UserModel.fromMap(json.decode(source), id);
}
