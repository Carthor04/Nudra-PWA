import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Gestiona permisos de notificaciones push (FCM) y el token del dispositivo.
///
/// IMPORTANTE — iOS Safari:
///   requestPermission() DEBE llamarse desde un gesto del usuario (tap de botón).
///   Si se llama en startup, iOS lo ignora silenciosamente y nunca muestra el prompt.
///
/// Flujo recomendado:
///   1. Al arrancar: llamar [initSilent] — solo guarda token si ya hay permiso.
///   2. Cuando el usuario toca "Activar notificaciones": llamar [requestAndInit].
class NotificationService {
  static const String _vapidKey =
      'BBPmnXazmCyZllIJV1ZILni2U41rgEKPJjQm5fw-D4MKDC8zUu_WXxGhgY-b0C7UwtTX4enTemKgZRWkZlfyzKk';

  static final _messaging = FirebaseMessaging.instance;
  static final _db = FirebaseFirestore.instance;

  /// Llama esto al arrancar la app (sin prompt).
  /// Si el permiso ya fue concedido previamente, registra/actualiza el token.
  /// Si no hay permiso, no hace nada — espera a que el usuario lo active.
  Future<void> initSilent(String userId) async {
    if (!kIsWeb) return;
    try {
      final settings = await _messaging.getNotificationSettings();
      final status = settings.authorizationStatus;
      if (status == AuthorizationStatus.authorized ||
          status == AuthorizationStatus.provisional) {
        await _saveToken(userId);
      } else {
        debugPrint('NotificationService: sin permiso aún (${status.name}).');
      }
    } catch (e) {
      debugPrint('NotificationService.initSilent error: $e');
    }
  }

  /// Llama esto DESDE UN BOTÓN (gesto del usuario).
  /// Muestra el prompt nativo de permisos y, si se concede, guarda el token.
  /// Devuelve true si el permiso fue concedido.
  Future<bool> requestAndInit(String userId) async {
    if (!kIsWeb) return false;
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      final granted =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      if (granted) {
        await _saveToken(userId);
        debugPrint('NotificationService: permiso concedido y token guardado.');
      } else {
        debugPrint('NotificationService: permiso denegado por el usuario.');
      }
      return granted;
    } catch (e) {
      debugPrint('NotificationService.requestAndInit error: $e');
      return false;
    }
  }

  /// Guarda/actualiza el token FCM en Firestore y escucha rotaciones.
  Future<void> _saveToken(String userId) async {
    final token = await _messaging.getToken(vapidKey: _vapidKey);
    if (token == null) {
      debugPrint('NotificationService: no se pudo obtener token FCM.');
      return;
    }
    await _db.collection('users').doc(userId).update({'fcmToken': token});
    debugPrint('NotificationService: token FCM guardado.');

    _messaging.onTokenRefresh.listen((newToken) async {
      try {
        await _db.collection('users').doc(userId).update({'fcmToken': newToken});
        debugPrint('NotificationService: token FCM actualizado.');
      } catch (_) {}
    });
  }

  /// Compatibilidad: alias de initSilent para el código existente.
  Future<void> init(String userId) => initSilent(userId);
}
