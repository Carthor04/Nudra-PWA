import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Resultado de requestAndInit con info de diagnóstico.
class NotifRequestResult {
  final bool granted;
  final String? errorMessage;
  const NotifRequestResult({required this.granted, this.errorMessage});
}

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

  /// Devuelve el estado del permiso como string: 'granted' | 'denied' | 'default'.
  /// Usa Firebase Messaging (más fiable que window.Notification.permission en iOS PWA).
  static Future<String> getPermissionStatus() async {
    if (!kIsWeb) return 'default';
    try {
      final settings = await _messaging.getNotificationSettings();
      switch (settings.authorizationStatus) {
        case AuthorizationStatus.authorized:
        case AuthorizationStatus.provisional:
          return 'granted';
        case AuthorizationStatus.denied:
          return 'denied';
        default:
          return 'default';
      }
    } catch (e) {
      debugPrint('getPermissionStatus error: $e');
      return 'default';
    }
  }

  /// Llama esto al arrancar la app (sin prompt).
  /// Si el permiso ya fue concedido previamente, registra/actualiza el token.
  /// Si no hay permiso, no hace nada — espera a que el usuario lo active.
  Future<void> initSilent(String userId) async {
    if (!kIsWeb) return;
    try {
      final status = await getPermissionStatus();
      if (status == 'granted') {
        await _saveToken(userId);
      } else {
        debugPrint('NotificationService: sin permiso aún ($status).');
      }
    } catch (e) {
      debugPrint('NotificationService.initSilent error: $e');
    }
  }

  /// Llama esto DESDE UN BOTÓN (gesto del usuario).
  /// Muestra el prompt nativo de permisos y, si se concede, guarda el token.
  /// Devuelve [NotifRequestResult] con resultado y mensaje de error descriptivo.
  Future<NotifRequestResult> requestAndInit(String userId) async {
    if (!kIsWeb) {
      return const NotifRequestResult(granted: false, errorMessage: 'Solo disponible en web.');
    }
    try {
      debugPrint('NotificationService.requestAndInit: solicitando permiso...');

      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      final status = settings.authorizationStatus;
      debugPrint('NotificationService.requestAndInit: status=${status.name}');

      final granted = status == AuthorizationStatus.authorized ||
          status == AuthorizationStatus.provisional;

      if (granted) {
        await _saveToken(userId);
        return const NotifRequestResult(granted: true);
      }

      // Construir mensaje de error según el estado real
      String errorMsg;
      switch (status) {
        case AuthorizationStatus.denied:
          errorMsg = 'Bloqueado. Ve a Ajustes → Nudra → Notificaciones.';
          break;
        case AuthorizationStatus.notDetermined:
          errorMsg = 'Permiso no determinado. Intenta de nuevo.';
          break;
        default:
          errorMsg = 'No se pudo activar (estado: ${status.name}).';
      }
      debugPrint('NotificationService.requestAndInit: $errorMsg');
      return NotifRequestResult(granted: false, errorMessage: errorMsg);
    } catch (e) {
      debugPrint('NotificationService.requestAndInit error: $e');
      final msg = 'Error al solicitar permiso: $e';
      return NotifRequestResult(granted: false, errorMessage: msg);
    }
  }

  /// Guarda/actualiza el token FCM en Firestore y escucha rotaciones.
  Future<void> _saveToken(String userId) async {
    try {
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
    } catch (e) {
      debugPrint('NotificationService._saveToken error: $e');
    }
  }

  /// Compatibilidad: alias de initSilent para el código existente.
  Future<void> init(String userId) => initSilent(userId);
}
