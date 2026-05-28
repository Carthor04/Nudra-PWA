import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
      body: TabBarView(
        controller: _tabController,
        children: const [
          AdminPedidosTab(),
          AdminRecetasTab(),
          AdminUsuariosTab(),
          AdminChatsTab(),
        ],
      ),
    );
  }
}
