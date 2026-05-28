import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/pedido_service.dart';
import '../../../core/widgets/blob_decoration.dart';
import 'recipe_selection_screen.dart';
import 'kit_detail_screen.dart';

class MyKitScreen extends ConsumerStatefulWidget {
  const MyKitScreen({super.key});

  @override
  ConsumerState<MyKitScreen> createState() => _MyKitScreenState();
}

class _MyKitScreenState extends ConsumerState<MyKitScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _pedidos = [];

  @override
  void initState() {
    super.initState();
    _loadPedidos();
  }

  Future<void> _loadPedidos() async {
    final user = ref.read(currentUserProvider);
    if (user != null) {
      try {
        final pedidos = await PedidoService().getTodosPedidos(user.uid);
        if (mounted) {
          setState(() {
            _pedidos = pedidos;
            _isLoading = false;
          });
        }
      } catch (e) {
        debugPrint('Error cargando pedidos en MyKitScreen: $e');
        if (mounted) setState(() => _isLoading = false);
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Color _estadoColor(String estado) {
    switch (estado) {
      case 'en_revision': return const Color(0xFFF5A623);
      case 'confirmado': return const Color(0xFF1D9E75);
      case 'en_camino': return Colors.blue;
      case 'entregado': return Colors.grey;
      case 'cancelado': return Colors.red;
      default: return Colors.grey;
    }
  }

  String _estadoLabel(String estado) {
    switch (estado) {
      case 'en_revision': return '⏳ En revisión';
      case 'confirmado': return '✅ Confirmado';
      case 'en_camino': return '🚚 En camino';
      case 'entregado': return '📦 Entregado';
      case 'cancelado': return '❌ Cancelado';
      default: return estado;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primaryAccent)),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const BlobDecoration(opacity: 0.12, alignment: Alignment.topRight, size: 200,
            imageUrl: 'https://images.unsplash.com/photo-1490645935967-10de6ba17061?auto=format&fit=crop&w=500&q=60'),
          const BlobDecoration(opacity: 0.10, alignment: Alignment.bottomLeft, size: 150,
            imageUrl: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=500&q=60'),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(24, 24, 24, 8),
                  child: Text('Mis Kits', style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.bold, fontSize: 28)),
                ),
                Expanded(child: _pedidos.isEmpty ? _buildSinPedido() : _buildListaPedidos()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSinPedido() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Imagen / ícono hero ──────────────────────────────────────────
          Container(
            height: 160,
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: 24, top: 24,
                  child: Text('🥦', style: TextStyle(fontSize: 40, color: Colors.white.withOpacity(0.2))),
                ),
                Positioned(
                  right: 28, bottom: 20,
                  child: Text('🍋', style: TextStyle(fontSize: 32, color: Colors.white.withOpacity(0.2))),
                ),
                Positioned(
                  right: 20, top: 18,
                  child: Text('🫑', style: TextStyle(fontSize: 28, color: Colors.white.withOpacity(0.2))),
                ),
                const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('🍳', style: TextStyle(fontSize: 52)),
                    SizedBox(height: 8),
                    Text(
                      'Tu primer kit Nudra\nestá a un paso',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // ── Cómo funciona ────────────────────────────────────────────────
          const Text(
            '¿Cómo funciona?',
            style: TextStyle(
              color: AppColors.primaryDark,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildStep('1', '🥗', 'Elige tus recetas',
              'Selecciona 3, 4 o 5 recetas de nuestra carta semanal.'),
          const SizedBox(height: 12),
          _buildStep('2', '📦', 'Recibimos tu pedido',
              'Preparamos todos los ingredientes frescos y los empacamos para ti.'),
          const SizedBox(height: 12),
          _buildStep('3', '🚚', 'Te lo llevamos a casa',
              'Tu kit llega a tu domicilio en León, Gto. el día que elijas.'),

          const SizedBox(height: 32),

          // ── CTA ──────────────────────────────────────────────────────────
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RecipeSelectionScreen()),
              ).then((_) => _loadPedidos());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.cta,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Armar mi kit esta semana',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                ),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward, color: Colors.white, size: 18),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildStep(String number, String emoji, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36, height: 36,
          decoration: const BoxDecoration(
            color: AppColors.primaryAccent,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(number, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$emoji  $title',
                style: const TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 3),
              Text(subtitle, style: const TextStyle(color: AppColors.secondaryText, fontSize: 13, height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildListaPedidos() {
    return RefreshIndicator(
      onRefresh: _loadPedidos,
      color: AppColors.primaryAccent,
      child: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: _pedidos.length + 1,
        itemBuilder: (context, index) {
          if (index == _pedidos.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16.0),
              child: OutlinedButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const RecipeSelectionScreen())).then((_) => _loadPedidos());
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(color: AppColors.primaryAccent),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('+ Nuevo kit', style: TextStyle(color: AppColors.primaryAccent, fontWeight: FontWeight.bold)),
              ),
            );
          }

          final pedido = _pedidos[index];
          final estado = pedido['estado'] ?? '';
          final semana = pedido['semana'] ?? '';
          final recetasNombres = List<String>.from(pedido['recetas'] ?? []);
          final recetasImagenes = List<String>.from(pedido['recetasImagenes'] ?? []);
          final total = pedido['total'] ?? 0;
          final entrega = pedido['entrega'] as Map<String, dynamic>? ?? {};
          final fechaEntrega = entrega['fecha'] ?? '';

          return Card(
            margin: const EdgeInsets.only(bottom: 16.0),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.borderInactive),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => KitDetailScreen(pedido: pedido))).then((_) => _loadPedidos());
              },
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Semana: $semana', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _estadoColor(estado).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _estadoColor(estado)),
                          ),
                          child: Text(_estadoLabel(estado), style: TextStyle(color: _estadoColor(estado), fontWeight: FontWeight.bold, fontSize: 10)),
                        )
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: List.generate(
                              recetasImagenes.length > 3 ? 3 : recetasImagenes.length, 
                              (idx) => Padding(
                                padding: const EdgeInsets.only(right: 8.0),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: CachedNetworkImage(
                                    imageUrl: recetasImagenes[idx],
                                    width: 40,
                                    height: 40,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => Container(color: AppColors.borderInactive, width: 40, height: 40),
                                    errorWidget: (context, url, err) => Container(color: AppColors.borderInactive, width: 40, height: 40, child: const Icon(Icons.restaurant, size: 20)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Text('${recetasNombres.length} recetas', style: const TextStyle(color: AppColors.secondaryText, fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Entrega: $fechaEntrega', style: const TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                        Text('\$$total MXN', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
