import 'dart:convert';

class SubscriptionModel {
  final String id;
  final String plan; // e.g., 'basico', 'premium'
  final List<String> deliveryDays; // e.g., ['Lunes', 'Jueves']
  final String status; // 'activo', 'pausado', 'cancelado'
  final String metodoPago;
  final DateTime proximoCobro;

  SubscriptionModel({
    required this.id,
    required this.plan,
    required this.deliveryDays,
    required this.status,
    required this.metodoPago,
    required this.proximoCobro,
  });

  Map<String, dynamic> toMap() {
    return {
      'plan': plan,
      'deliveryDays': deliveryDays,
      'status': status,
      'metodoPago': metodoPago,
      'proximoCobro': proximoCobro.toIso8601String(),
    };
  }

  factory SubscriptionModel.fromMap(Map<String, dynamic> map, String id) {
    return SubscriptionModel(
      id: id,
      plan: map['plan'] ?? 'basico',
      deliveryDays: List<String>.from(map['deliveryDays'] ?? []),
      status: map['status'] ?? 'inactivo',
      metodoPago: map['metodoPago'] ?? '',
      proximoCobro: DateTime.tryParse(map['proximoCobro'] ?? '') ?? DateTime.now(),
    );
  }

  String toJson() => json.encode(toMap());

  factory SubscriptionModel.fromJson(String source, String id) => SubscriptionModel.fromMap(json.decode(source), id);
}
