import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/notification_service.dart';
import 'admin_pedidos_tab.dart';
import 'admin_recetas_tab.dart';
import 'admin_usuarios_tab.dart';
import 'admin_chats_tab.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Estado de notificaciones push
  // 'granted' | 'denied' | 'default' | 'loading'
  String _notifStatus = 'loading';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _initNotifications();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Verifica el permiso actual y, si ya está concedido, refresca el token FCM.
  Future<void> _initNotifications() async {
    final status = await NotificationService.getPermissionStatus();
    if (!mounted) return;

    setState(() => _notifStatus = status);

    if (status == 'granted') {
      // Permiso ya concedido: refrescar/guardar token silenciosamente
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        await NotificationService().initSilent(uid);
      }
    }
  }

  // Llamado desde el botón "Activar" del banner — requiere gesto del usuario.
  Future<void> _requestNotifications() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    // Capturar messenger antes del await para evitar uso de context async.
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _notifStatus = 'loading');

    final result = await NotificationService().requestAndInit(uid);

    if (!mounted) return;

    if (result.granted) {
      setState(() => _notifStatus = 'granted');
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Notificaciones activadas. Recibirás alertas de nuevos pedidos y chats.'),
          backgroundColor: AppColors.primaryAccent,
        ),
      );
    } else {
      // Actualizar status real del navegador
      final status = await NotificationService.getPermissionStatus();
      if (!mounted) return;
      setState(() => _notifStatus = status);
      if (result.errorMessage != null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(result.errorMessage!),
            backgroundColor: Colors.orange.shade700,
          ),
        );
      }
    }
  }

  // Banner compacto que aparece cuando el permiso no está concedido.
  Widget _buildNotifBanner() {
    if (_notifStatus == 'granted') return const SizedBox.shrink();

    // Si el usuario ya denegó, mostramos un aviso menos intrusivo.
    final isDenied = _notifStatus == 'denied';

    return Material(
      color: isDenied ? Colors.orange.shade800 : AppColors.primaryDark,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(
              isDenied ? Icons.notifications_off_outlined : Icons.notifications_outlined,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isDenied
                    ? 'Notificaciones bloqueadas en el navegador. Activalas desde Ajustes del sitio.'
                    : 'Activa notificaciones para recibir alertas de nuevos pedidos y chats.',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
            if (!isDenied) ...[
              const SizedBox(width: 8),
              _notifStatus == 'loading'
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : TextButton(
                      onPressed: _requestNotifications,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.mint,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Activar',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Panel Admin',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primaryDark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.cta,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          tabs: const [
            Tab(icon: Icon(Icons.receipt_long, size: 20), text: 'Pedidos'),
            Tab(icon: Icon(Icons.menu_book, size: 20), text: 'Recetas'),
            Tab(icon: Icon(Icons.people, size: 20), text: 'Usuarios'),
            Tab(icon: Icon(Icons.chat_bubble_outline, size: 20), text: 'Chats'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Banner de notificaciones: visible solo si el permiso no está concedido
          _buildNotifBanner(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                AdminPedidosTab(),
                AdminRecetasTab(),
                AdminUsuariosTab(),
                AdminChatsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
