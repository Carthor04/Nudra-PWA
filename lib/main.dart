import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging_web/firebase_messaging_web.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'core/theme/app_theme.dart';
import 'core/firebase/firebase_options.dart';
import 'core/providers/auth_provider.dart';
import 'features/splash/views/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Registrar firebase_messaging_web explícitamente.
  //
  // El archivo web_plugin_registrant.dart auto-generado puede quedar desactualizado
  // en builds en caché y omitir este plugin, lo que provoca que FirebaseMessaging
  // caiga al canal nativo (plugins.flutter.io/firebase_messaging) y lance
  // MissingPluginException en Flutter Web.
  //
  // Llamar registerWith() aquí garantiza que FirebaseMessagingPlatform.instance
  // siempre apunte a la implementación web antes de cualquier llamada FCM.
  if (kIsWeb) {
    FirebaseMessagingWeb.registerWith(webPluginRegistrar);
  }

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp>
    with SingleTickerProviderStateMixin {
  // ── Root keepalive ─────────────────────────────────────────────────────────
  // Este ticker vive en la RAÍZ del árbol, activo durante TODA la vida de la
  // app — incluyendo transiciones entre rutas donde las animaciones de cada
  // pantalla pueden tener un "gap" de un frame.
  //
  // En iOS PWA, si hay aunque sea UN frame sin rAF programado, iOS puede
  // decidir throttlear el loop. Un AnimationController aquí garantiza que
  // Flutter siempre tiene rAF activo, sin importar qué pantalla esté visible.
  late AnimationController _rootTicker;

  @override
  void initState() {
    super.initState();
    _rootTicker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
  }

  @override
  void dispose() {
    _rootTicker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(authStateProvider);

    // AnimatedBuilder con child pre-construido: el builder se ejecuta cada frame
    // pero MaterialApp NO se reconstruye (Flutter detecta que child no cambió).
    // Costo de performance: prácticamente cero — solo el elemento AnimatedBuilder
    // se marca dirty cada frame.
    return AnimatedBuilder(
      animation: _rootTicker,
      builder: (context, child) => child!,
      child: MaterialApp(
        title: 'Nudra PWA',
        theme: AppTheme.lightTheme,
        builder: (context, child) {
          // Align.topCenter en lugar de Center: limita el ancho a 430px
          // pero alinea desde el TOP, evitando cualquier offset vertical
          // que Center pudiera introducir al centrar también verticalmente.
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: child!,
            ),
          );
        },
        home: const SplashScreen(),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('es', 'MX'),
          Locale('en', 'US'),
        ],
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
