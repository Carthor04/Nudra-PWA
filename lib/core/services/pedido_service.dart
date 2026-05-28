import 'package:flutter/foundation.dart' show debugPrint;
import 'package:cloud_firestore/cloud_firestore.dart';

class PedidoService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<String> crearPedido({
    required String userId,
    required List<String> recetas,
    required List<String> recetasImagenes,
    required String porciones,
    required int total,
    required Map<String, String> entrega,
    String estado = 'pendiente_pago',
  }) async {
    final docRef = await _db.collection('pedidos').add({
      'userId': userId,
      'recetas': recetas,
      'recetasImagenes': recetasImagenes,
      'semana': _semanaActual(),
      'estado': estado,
      'porciones': porciones,
      'total': total,
      'entrega': entrega,
      'creadoEn': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  /// Devuelve el pedido en estado [pendiente_pago] del usuario, si existe.
  /// Nota: NO se usa orderBy junto con where para evitar requerir un índice
  /// compuesto en Firestore. El sort se hace en código.
  Future<Map<String, dynamic>?> getPedidoPendientePago(String userId) async {
    try {
      final snapshot = await _db
          .collection('pedidos')
          .where('userId', isEqualTo: userId)
          .where('estado', isEqualTo: 'pendiente_pago')
          .get();
      if (snapshot.docs.isEmpty) return null;
      // Ordenar por más reciente en código
      final docs = snapshot.docs.toList()
        ..sort((a, b) {
          final at = a.data()['creadoEn'] as Timestamp?;
          final bt = b.data()['creadoEn'] as Timestamp?;
          if (at == null) return 1;
          if (bt == null) return -1;
          return bt.compareTo(at);
        });
      final data = docs.first.data();
      data['id'] = docs.first.id;
      return data;
    } catch (e) {
      debugPrint('getPedidoPendientePago error: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getPedidoActivo(String userId) async {
    try {
      final snapshot = await _db
          .collection('pedidos')
          .where('userId', isEqualTo: userId)
          .where('estado', whereIn: ['en_revision', 'confirmado', 'en_camino'])
          .get();
      if (snapshot.docs.isEmpty) return null;
      final docs = snapshot.docs.toList();
      // Ordenar por fecha de entrega más próxima
      docs.sort((a, b) {
        final aFecha = a.data()['entrega']?['fecha'] ?? '';
        final bFecha = b.data()['entrega']?['fecha'] ?? '';
        // Parsear fecha formato d/m/yyyy
        DateTime? parseDate(String s) {
          try {
            final parts = s.split('/');
            if (parts.length == 3) {
              return DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
            }
          } catch (_) {}
          return null;
        }
        final da = parseDate(aFecha);
        final db = parseDate(bFecha);
        if (da == null) return 1;
        if (db == null) return -1;
        return da.compareTo(db);
      });
      final data = docs.first.data();
      data['id'] = docs.first.id;
      return data;
    } catch (e) {
      debugPrint('getPedidoActivo error: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getTodosPedidosActivos(String userId) async {
    try {
      final snapshot = await _db
          .collection('pedidos')
          .where('userId', isEqualTo: userId)
          .where('estado', whereIn: ['en_revision', 'confirmado', 'en_camino', 'entregado'])
          .get();
      final docs = snapshot.docs.toList();
      docs.sort((a, b) {
        final aTime = a.data()['creadoEn'];
        final bTime = b.data()['creadoEn'];
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return (bTime as Timestamp).compareTo(aTime as Timestamp);
      });
      return docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      debugPrint('getTodosPedidosActivos error: \$e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> getUltimoPedido(String userId) async {
    try {
      final snapshot = await _db
          .collection('pedidos')
          .where('userId', isEqualTo: userId)
          .orderBy('creadoEn', descending: true)
          .limit(1)
          .get();
      if (snapshot.docs.isEmpty) return null;
      final data = snapshot.docs.first.data();
      data['id'] = snapshot.docs.first.id;
      return data;
    } catch (e) {
      debugPrint('getUltimoPedido error: $e');
      return null;
    }
  }

  Future<void> actualizarPedido(String pedidoId, Map<String, dynamic> data) async {
    await _db.collection('pedidos').doc(pedidoId).update(data);
  }

  Future<void> deletePedido(String pedidoId) async {
    await _db.collection('pedidos').doc(pedidoId).delete();
  }

  Future<List<Map<String, dynamic>>> getTodosPedidos(String userId) async {
    try {
      final snapshot = await _db
          .collection('pedidos')
          .where('userId', isEqualTo: userId)
          .get();
      final docs = snapshot.docs.toList();
      docs.sort((a, b) {
        final aTime = a.data()['creadoEn'];
        final bTime = b.data()['creadoEn'];
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return (bTime as Timestamp).compareTo(aTime as Timestamp);
      });
      return docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      debugPrint('getTodosPedidos error: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getAllPedidosAdmin() async {
    try {
      final snapshot = await _db
          .collection('pedidos')
          .orderBy('creadoEn', descending: true)
          .get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      debugPrint('getAllPedidosAdmin error: $e');
      return [];
    }
  }

  String _semanaActual() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    return '${monday.day}/${monday.month} - ${sunday.day}/${sunday.month}';
  }
}
