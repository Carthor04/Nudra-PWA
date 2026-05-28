import 'dart:async';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:js' as js;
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
/// Usa la Web Notification API (dart:html) para solicitar permisos y evita
/// MissingPluginException de firebase_messaging en Flutter Web.
///
/// IMPORTANTE — iOS Safari:
///   requestPermission() DEBE llamarse desde un gesto del usuario (tap de botón).
class NotificationService {
  static const String _vapidKey =
      'BBPmnXazmCyZllIJV1ZILni2U41rgEKPJjQm5fw-D4MKDC8zUu_WXxGhgY-b0C7UwtTX4enTemKgZRWkZlfyzKk';

  static final _messaging = FirebaseMessaging.instance;
  static final _db = FirebaseFirestore.instance;

  /// Devuelve el estado del permiso: 'granted' | 'denied' | 'default'.
  /// Lee directamente de window.Notification.permission (API estándar web).
  static Future<String> getPermissionStatus() async {
    if (!kIsWeb) return 'default';
    try {
      return js.context['Notification']?['permission']?.toString() ?? 'default';
    } catch (e) {
      debugPrint('getPermissionStatus error: $e');
      return 'default';
    }
  }

  /// Llama esto al arrancar la app (sin prompt).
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
  ///
  /// Usa dart:html Notification.requestPermission() en lugar de
  /// firebase_messaging para evitar MissingPluginException en Flutter Web.
  Future<NotifRequestResult> requestAndInit(String userId) async {
    if (!kIsWeb) {
      return const NotifRequestResult(
          granted: false, errorMessage: 'Solo disponible en web.');
    }

    try {
      debugPrint('NotificationService: solicitando permiso via Web API...');

      // ── Usar la Web Notification API nativa ──────────────────────────────
      // firebase_messaging.requestPermission() falla en Flutter Web con
      // MissingPluginException. La API del navegador es equivalente y funciona.
      final String permission = await html.Notification.requestPermission();
      debugPrint('NotificationService: Notification.permission=$permission');

      if (permission != 'granted') {
        final msg = permission == 'denied'
            ? 'Bloqueado por iOS. Ve a Ajustes → Nudra → Notificaciones.'
            : 'Permiso no concedido (estado: $permission).';
        return NotifRequestResult(granted: false, errorMessage: msg);
      }

      // ── Permiso concedido → obtener token FCM ────────────────────────────
      await _saveToken(userId);
      return const NotifRequestResult(granted: true);
    } catch (e) {
      debugPrint('NotificationService.requestAndInit error: $e');
      return NotifRequestResult(
          granted: false, errorMessage: 'Error: $e');
    }
  }

  /// Obtiene y guarda el token FCM en Firestore.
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
        } catch (_) {}
      });
    } catch (e) {
      debugPrint('NotificationService._saveToken error: $e');
      rethrow;
    }
  }

  /// Compatibilidad: alias de initSilent para el código existente.
  Future<void> init(String userId) => initSilent(userId);
}
