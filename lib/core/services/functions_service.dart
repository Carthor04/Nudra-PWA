import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:firebase_auth/firebase_auth.dart';

/// Llama a las Cloud Functions de Firebase via un endpoint de mismo origen
/// expuesto en Firebase Hosting (/api/...).
///
/// Razón: el paquete cloud_functions falla en Flutter Web (dart2js) con
/// "Int64 accessor not supported". Llamar a /api/crear-pago (mismo origen)
/// evita CORS y el problema de interop de Dart.
class FunctionsService {
  /// Crea un PaymentIntent en Stripe y devuelve el clientSecret.
  static Future<String> crearPagoIntent(String pedidoId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('No hay sesión activa');

    final token = await user.getIdToken();

    debugPrint('crearPagoIntent → POST /api/crear-pago  pedidoId=$pedidoId');

    try {
      final request = await html.HttpRequest.request(
        '/api/crear-pago',
        method: 'POST',
        requestHeaders: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        sendData: jsonEncode({'pedidoId': pedidoId}),
      );

      debugPrint('crearPagoIntent ← status=${request.status} body=${request.responseText}');

      final body = jsonDecode(request.responseText ?? '{}') as Map<String, dynamic>;

      if (request.status != 200) {
        final errMsg = (body['error'] as Map<String, dynamic>?)?['message']
            ?? 'Error HTTP ${request.status}';
        throw Exception(errMsg);
      }

      final clientSecret = body['clientSecret']?.toString();
      if (clientSecret == null || clientSecret.isEmpty) {
        throw Exception('No se recibió clientSecret. Respuesta: $body');
      }

      return clientSecret;
    } on html.ProgressEvent {
      throw Exception('Error de conexión. Verifica tu red e inténtalo de nuevo.');
    } catch (e) {
      debugPrint('crearPagoIntent error: $e');
      rethrow;
    }
  }
}
