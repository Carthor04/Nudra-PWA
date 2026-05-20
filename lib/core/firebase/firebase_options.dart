import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return const FirebaseOptions(
      apiKey: "AIzaSyBsLpEw6vDebZub5kTG_FR73QQd9fwml-k",
      appId: "1:827401328955:web:7e946f612f9ecb18883f1e",
      messagingSenderId: "827401328955",
      projectId: "nudra-app",
      authDomain: "nudra-app.firebaseapp.com",
      storageBucket: "nudra-app.firebasestorage.app",
    );
  }
}
