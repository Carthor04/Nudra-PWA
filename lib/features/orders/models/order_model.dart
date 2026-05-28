import 'dart:convert';

class OrderModel {
  final String id;
  final String userId;
  final String week; // Identificador de la semana, e.g. "2026-W15"
  final List<String> selectedRecipeIds;
  final String deliveryStatus; // e.g., "preparando", "en_camino", "entregado"

  OrderModel({
    required this.id,
    required this.userId,
    required this.week,
    required this.selectedRecipeIds,
    required this.deliveryStatus,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'week': week,
      'selectedRecipeIds': selectedRecipeIds,
      'deliveryStatus': deliveryStatus,
    };
  }

  factory OrderModel.fromMap(Map<String, dynamic> map, String id) {
    return OrderModel(
      id: id,
      userId: map['userId'] ?? '',
      week: map['week'] ?? '',
      selectedRecipeIds: List<String>.from(map['selectedRecipeIds'] ?? []),
      deliveryStatus: map['deliveryStatus'] ?? 'preparando',
    );
  }

  String toJson() => json.encode(toMap());

  factory OrderModel.fromJson(String source, String id) => OrderModel.fromMap(json.decode(source), id);
}
