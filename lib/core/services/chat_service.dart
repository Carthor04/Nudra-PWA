import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Enviar mensaje ──────────────────────────────────────────────────────────

  Future<void> sendMessage({
    required String userId,
    required String text,
    required bool isAdmin,
    required String senderName,
  }) async {
    final batch = _db.batch();
    final now = FieldValue.serverTimestamp();

    // Agregar mensaje a la subcolección
    final msgRef = _db.collection('chats').doc(userId).collection('messages').doc();
    batch.set(msgRef, {
      'text': text.trim(),
      'isAdmin': isAdmin,
      'senderName': senderName,
      'timestamp': now,
    });

    // Actualizar metadata del chat
    final chatRef = _db.collection('chats').doc(userId);
    batch.set(chatRef, {
      'userId': userId,
      'lastMessage': text.trim(),
      'lastAt': now,
      // Si el admin escribe, resetea unread del usuario; y viceversa
      if (isAdmin) 'unreadUser': FieldValue.increment(1),
      if (!isAdmin) 'unreadAdmin': FieldValue.increment(1),
    }, SetOptions(merge: true));

    await batch.commit();
  }

  // ── Mensajes en tiempo real (StreamBuilder) ─────────────────────────────────

  Stream<QuerySnapshot<Map<String, dynamic>>> messagesStream(String userId) {
    return _db
        .collection('chats')
        .doc(userId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots();
  }

  // ── Lista de chats para el admin ────────────────────────────────────────────

  Stream<QuerySnapshot<Map<String, dynamic>>> chatListStream() {
    return _db
        .collection('chats')
        .orderBy('lastAt', descending: true)
        .snapshots();
  }

  // ── Metadata de un chat (para badge de unread) ──────────────────────────────

  Stream<DocumentSnapshot<Map<String, dynamic>>> chatMetaStream(String userId) {
    return _db.collection('chats').doc(userId).snapshots();
  }

  // ── Marcar como leído ───────────────────────────────────────────────────────

  Future<void> markRead(String userId, {required bool byAdmin}) async {
    try {
      await _db.collection('chats').doc(userId).set(
        {if (byAdmin) 'unreadAdmin': 0 else 'unreadUser': 0},
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('markRead error: $e');
    }
  }

  // ── Unread count para el usuario (badge en AppBar) ──────────────────────────

  Future<int> getUnreadUser(String userId) async {
    try {
      final doc = await _db.collection('chats').doc(userId).get();
      return (doc.data()?['unreadUser'] as int?) ?? 0;
    } catch (_) {
      return 0;
    }
  }
}
