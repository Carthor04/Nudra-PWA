import 'package:flutter_riverpod/flutter_riverpod.dart';

// Simulando el UserCredential de Firebase
class FakeUserCredential {
  final String uid;
  FakeUserCredential(this.uid);
}

class AuthController extends Notifier<AsyncValue<FakeUserCredential?>> {
  @override
  AsyncValue<FakeUserCredential?> build() => const AsyncValue.data(null);

  // Ejemplo de Lógica de Registro
  Future<void> register(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      // Simula: await ref.read(firebaseAuthProvider).createUserWithEmailAndPassword(email, password);
      await Future.delayed(const Duration(seconds: 1));
      state = AsyncValue.data(FakeUserCredential('user_123'));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  // Ejemplo de Lógica de Inicio de Sesión
  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      // Simula: await ref.read(firebaseAuthProvider).signInWithEmailAndPassword(email, password);
      await Future.delayed(const Duration(seconds: 1));
      state = AsyncValue.data(FakeUserCredential('user_123'));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  // Ejemplo de Cierre de Sesión
  Future<void> logout() async {
    state = const AsyncValue.loading();
    try {
      // Simula: await ref.read(firebaseAuthProvider).signOut();
      await Future.delayed(const Duration(milliseconds: 500));
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final authControllerProvider = NotifierProvider<AuthController, AsyncValue<FakeUserCredential?>>(() {
  return AuthController();
});
