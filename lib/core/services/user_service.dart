import 'package:cloud_firestore/cloud_firestore.dart';

class UserService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── Perfil básico ───────────────────────────────────────────────────────────

  Future<void> createUserProfile(String uid, String name, String email) async {
    final docRef = _db.collection('users').doc(uid);
    final docSnap = await docRef.get();

    if (!docSnap.exists) {
      await docRef.set({
        'name': name,
        'email': email,
        'porciones': '2',
        'perfilActivo': 'Saludable',
        'restricciones': {
          'lacteos': false,
          'gluten': false,
          'mariscos': false,
          'nueces': false,
          'azucar': false,
        },
        'nudraScore': 40,
        'role': 'user',
        'creadoEn': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    final docSnap = await _db.collection('users').doc(uid).get();
    if (docSnap.exists) {
      final data = docSnap.data()!;
      data['uid'] = uid;
      return data;
    }
    return null;
  }

  Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    await _db.collection('users').doc(uid).update(data);
  }

  Future<bool> isOnboardingCompleto(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return false;
    return doc.data()?['onboardingCompleto'] ?? false;
  }

  Future<String> getUserRole(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    return doc.data()?['role'] ?? 'user';
  }

  Future<String> getUserName(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    final name = doc.data()?['name'] ?? '';
    final email = doc.data()?['email'] ?? uid;
    return name.isNotEmpty ? name : email;
  }

  // ─── Admin ───────────────────────────────────────────────────────────────────

  /// Devuelve todos los usuarios ordenados por fecha de creación.
  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final snapshot = await _db
        .collection('users')
        .orderBy('creadoEn', descending: true)
        .get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['uid'] = doc.id;
      return data;
    }).toList();
  }

  /// Cambia el rol de un usuario ('user' | 'admin').
  Future<void> setUserRole(String uid, String role) async {
    await _db.collection('users').doc(uid).update({'role': role});
  }

  /// Elimina el perfil de un usuario (no elimina Firebase Auth).
  Future<void> deleteUserProfile(String uid) async {
    await _db.collection('users').doc(uid).delete();
  }
}
