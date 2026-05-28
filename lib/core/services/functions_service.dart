import 'dart:async';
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
  ///
  /// Reintenta automáticamente una vez si falla con error de red.
  /// El primer intento puede fallar por cold start del Cloud Function
  /// (~4 s de arranque en frío tras períodos de inactividad).
  static Future<String> crearPagoIntent(String pedidoId) async {
    const maxIntentos = 2;

    for (var intento = 1; intento <= maxIntentos; intento++) {
      try {
        return await _crearPagoIntentOnce(pedidoId);
      } on _NetworkError catch (e) {
        debugPrint('crearPagoIntent: intento $intento falló (red): $e');
        if (intento < maxIntentos) {
          // Esperar 2 s antes de reintentar — tiempo suficiente para
          // que el Cloud Function complete su cold start.
          await Future.delayed(const Duration(seconds: 2));
          continue;
        }
        throw Exception(
          'Sin conexión con el servidor de pago. '
          'Verifica tu red e inténtalo de nuevo.',
        );
      }
    }
    // Nunca se alcanza, pero el compilador lo requiere.
    throw Exception('Error inesperado en crearPagoIntent');
  }

  static Future<String> _crearPagoIntentOnce(String pedidoId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('No hay sesión activa');

    // forceRefresh: false → usa el token en caché si sigue vigente.
    // Si está por expirar, Firebase lo renueva automáticamente.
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

      debugPrint(
        'crearPagoIntent ← status=${request.status} body=${request.responseText}',
      );

      final body =
          jsonDecode(request.responseText ?? '{}') as Map<String, dynamic>;

      if (request.status != 200) {
        final errMsg =
            (body['error'] as Map<String, dynamic>?)?['message'] ??
            'Error HTTP ${request.status}';
        throw Exception(errMsg);
      }

      final clientSecret = body['clientSecret']?.toString();
      if (clientSecret == null || clientSecret.isEmpty) {
        throw Exception('No se recibió clientSecret. Respuesta: $body');
      }

      return clientSecret;
    } on html.ProgressEvent {
      // ProgressEvent = falla de red (offline, cold start, iOS interrumpió XHR).
      throw _NetworkError('ProgressEvent al llamar /api/crear-pago');
    }
  }
}

/// Error interno para distinguir fallos de red de errores de aplicación.
class _NetworkError implements Exception {
  final String message;
  const _NetworkError(this.message);
  @override
  String toString() => '_NetworkError: $message';
}
