import 'package:cloud_firestore/cloud_firestore.dart';

class RecipeService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── Usuario ────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getRecetasActivas() async {
    final snapshot = await _db
        .collection('recetas')
        .where('active', isEqualTo: true)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      data['isSelected'] = false;
      return data;
    }).toList();
  }

  Future<Map<String, dynamic>?> getRecetaPorNombre(String nombre) async {
    final snapshot = await _db
        .collection('recetas')
        .where('titulo', isEqualTo: nombre)
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return null;
    final data = snapshot.docs.first.data();
    data['id'] = snapshot.docs.first.id;
    return data;
  }

  Future<Map<String, dynamic>?> getRecetaPorId(String id) async {
    final doc = await _db.collection('recetas').doc(id).get();
    if (!doc.exists) return null;
    final data = doc.data()!;
    data['id'] = doc.id;
    return data;
  }

  // ─── Admin ───────────────────────────────────────────────────────────────────

  /// Devuelve TODAS las recetas (activas e inactivas), ordenadas por título.
  Future<List<Map<String, dynamic>>> getAllRecetasAdmin() async {
    final snapshot = await _db
        .collection('recetas')
        .orderBy('titulo')
        .get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return data;
    }).toList();
  }

  /// Crea una receta nueva y devuelve su ID.
  Future<String> createReceta(Map<String, dynamic> data) async {
    final docRef = await _db.collection('recetas').add(data);
    return docRef.id;
  }

  /// Actualiza campos de una receta existente.
  Future<void> updateReceta(String id, Map<String, dynamic> data) async {
    await _db.collection('recetas').doc(id).update(data);
  }

  /// Elimina permanentemente una receta.
  Future<void> deleteReceta(String id) async {
    await _db.collection('recetas').doc(id).delete();
  }

  /// Activa o desactiva una receta (soft delete).
  Future<void> toggleRecetaActive(String id, bool active) async {
    await _db.collection('recetas').doc(id).update({'active': active});
  }
}
