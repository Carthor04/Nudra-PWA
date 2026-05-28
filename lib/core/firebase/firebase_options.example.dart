// firebase_options.example.dart
//
// Copia este archivo como firebase_options.dart y rellena los valores
// con los de tu propio proyecto de Firebase.
//
// Cómo obtenerlos:
//   1. Ve a https://console.firebase.google.com → tu proyecto
//   2. Configuración del proyecto → Tus apps → Web
//   3. Copia el objeto firebaseConfig

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return const FirebaseOptions(
      apiKey: 'YOUR_API_KEY',
      appId: 'YOUR_APP_ID',
      messagingSenderId: 'YOUR_MESSAGING_SENDER_ID',
      projectId: 'YOUR_PROJECT_ID',
      authDomain: 'YOUR_PROJECT_ID.firebaseapp.com',
      storageBucket: 'YOUR_PROJECT_ID.firebasestorage.app',
    );
  }
}
