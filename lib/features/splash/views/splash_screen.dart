import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../auth/views/login_screen.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/layout_with_nav.dart';
import '../../../core/services/pedido_service.dart';
import '../../../core/services/notification_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _opacity = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    Timer(const Duration(milliseconds: 800), _navigate);
  }

  Future<void> _navigate() async {
    if (!mounted) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      Navigator.pushReplacement(
        context,
        // Sin animación de transición: elimina la ventana donde iOS
        // podría pausar rAF durante el fade/slide de MaterialPageRoute.
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const LoginScreen(),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
      );
      return;
    }

    // Navegar sin animación de transición
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const LayoutWithNav(),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );

    // Fire-and-forget después de navegar
    NotificationService().initSilent(user.uid);
    _handlePaymentReturn(user.uid);
  }

  Future<void> _handlePaymentReturn(String userId) async {
    final queryParams = Uri.base.queryParameters;
    if (queryParams['pago'] != 'ok') return;
    final pedidoId = queryParams['pedido'];
    if (pedidoId != null && pedidoId.isNotEmpty) {
      await PedidoService().actualizarPedido(pedidoId, {'estado': 'en_revision'});
    } else {
      final pedido = await PedidoService().getPedidoPendientePago(userId);
      if (pedido != null) {
        await PedidoService().actualizarPedido(pedido['id'], {'estado': 'en_revision'});
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: Center(
        child: AnimatedBuilder(
          animation: _opacity,
          builder: (context, _) => Opacity(
            opacity: _opacity.value,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.soup_kitchen, size: 80, color: Colors.white),
                const SizedBox(height: 16),
                Text(
                  'nudra',
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        color: Colors.white,
                        fontSize: 48,
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Ingredientes frescos. Recetas reales.',
                  style: TextStyle(
                    color: AppColors.mint.withOpacity(0.8),
                    fontSize: 14,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Nutre diferente.',
                  style: TextStyle(
                    color: AppColors.mint.withOpacity(0.6),
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
