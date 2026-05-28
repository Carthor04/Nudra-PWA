import 'package:flutter/material.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import '../../../core/theme/app_colors.dart';
import '../../../core/services/pedido_service.dart';
import '../../../core/services/user_service.dart';
import 'admin_pedido_detail_screen.dart';

class AdminPedidosTab extends StatefulWidget {
  const AdminPedidosTab({super.key});

  @override
  State<AdminPedidosTab> createState() => _AdminPedidosTabState();
}

class _AdminPedidosTabState extends State<AdminPedidosTab> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _pedidos = [];
  String _filtroEstado = 'todos';
  final PedidoService _pedidoService = PedidoService();
  final UserService _userService = UserService();

  static const _estados = ['todos', 'pendiente_pago', 'en_revision', 'confirmado', 'en_camino', 'entregado', 'cancelado'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final pedidos = await _pedidoService.getAllPedidosAdmin();
    if (mounted) setState(() { _pedidos = pedidos; _isLoading = false; });
  }

  List<Map<String, dynamic>> get _pedidosFiltrados {
    if (_filtroEstado == 'todos') return _pedidos;
    return _pedidos.where((p) => p['estado'] == _filtroEstado).toList();
  }

  Color _estadoColor(String estado) {
    switch (estado) {
      case 'pendiente_pago': return Colors.orange.shade700;
      case 'en_revision': return AppColors.cta;
      case 'confirmado':  return AppColors.primaryAccent;
      case 'en_camino':   return Colors.blue;
      case 'entregado':   return Colors.grey;
      case 'cancelado':   return Colors.red;
      default:            return Colors.grey;
    }
  }

  String _estadoLabel(String estado) {
    switch (estado) {
      case 'todos':          return 'Todos';
      case 'pendiente_pago': return 'Pago pendiente';
      case 'en_revision':    return 'En revisión';
      case 'confirmado':     return 'Confirmado';
      case 'en_camino':      return 'En camino';
      case 'entregado':      return 'Entregado';
      case 'cancelado':      return 'Cancelado';
      default:               return estado;
    }
  }

  Future<void> _deletePedido(Map<String, dynamic> pedido) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar pedido'),
        content: const Text('¿Estás seguro? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _pedidoService.deletePedido(pedido['id']);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Filtros de estado
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: _estados.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final e = _estados[i];
              final selected = e == _filtroEstado;
              return ChoiceChip(
                label: Text(_estadoLabel(e), style: const TextStyle(fontSize: 12)),
                selected: selected,
                selectedColor: AppColors.primaryAccent,
                labelStyle: TextStyle(color: selected ? Colors.white : AppColors.primaryDark),
                onSelected: (_) => setState(() => _filtroEstado = e),
              );
            },
          ),
        ),
        const Divider(height: 1),
        // Lista de pedidos
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent))
              : _pedidosFiltrados.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.inbox_outlined, size: 48, color: AppColors.borderInactive),
                          const SizedBox(height: 12),
                          Text('Sin pedidos', style: TextStyle(color: AppColors.secondaryText)),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _pedidosFiltrados.length,
                        itemBuilder: (_, i) {
                          final pedido = _pedidosFiltrados[i];
                          return FutureBuilder<Map<String, dynamic>?>(
                            future: _userService.getUserProfile(pedido['userId'] ?? ''),
                            builder: (_, snap) => _PedidoCard(
                              pedido: pedido,
                              userService: _userService,
                              estadoColor: _estadoColor,
                              estadoLabel: _estadoLabel,
                              userPhone: snap.data?['telefono'] as String?,
                              onEstadoChanged: (nuevoEstado) async {
                                setState(() => pedido['estado'] = nuevoEstado);
                                await _pedidoService.actualizarPedido(
                                  pedido['id'],
                                  {'estado': nuevoEstado},
                                );
                                _load();
                              },
                              onDelete: () => _deletePedido(pedido),
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AdminPedidoDetailScreen(pedido: pedido),
                                  ),
                                );
                                // Recargar por si el estado cambió en la pantalla de detalle
                                _load();
                              },
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}

class _PedidoCard extends StatelessWidget {
  final Map<String, dynamic> pedido;
  final UserService userService;
  final Color Function(String) estadoColor;
  final String Function(String) estadoLabel;
  final ValueChanged<String> onEstadoChanged;
  final VoidCallback onDelete;
  final VoidCallback onTap;
  final String? userPhone;

  const _PedidoCard({
    required this.pedido,
    required this.userService,
    required this.estadoColor,
    required this.estadoLabel,
    required this.onEstadoChanged,
    required this.onDelete,
    required this.onTap,
    this.userPhone,
  });

  void _openWhatsApp(String nombre, String estado) {
    final phone = (userPhone ?? '').replaceAll(RegExp(r'\D'), '');
    if (phone.isEmpty) return;

    final mensajes = {
      'en_revision':    '¡Hola $nombre! 👋 Recibimos tu pedido de Nudra y está en revisión. Te confirmamos en breve. 🥗',
      'confirmado':     '¡Hola $nombre! ✅ Tu pedido de Nudra ha sido confirmado. Prepárate para cocinar rico esta semana. 🍳',
      'en_camino':      '¡Hola $nombre! 🚚 Tu kit de Nudra está en camino. ¡Ya casi llega con ingredientes frescos para ti! 📦',
      'entregado':      '¡Hola $nombre! 📦 Tu kit de Nudra fue entregado. ¡Buen provecho! Si tienes alguna duda escríbenos. 😊',
      'cancelado':      '¡Hola $nombre! Lamentamos informarte que tu pedido de Nudra fue cancelado. Contáctanos para más información.',
      'pendiente_pago': '¡Hola $nombre! Notamos que tu pedido de Nudra quedó pendiente de pago. ¿Podemos ayudarte a completarlo? 💳',
    };

    final texto = mensajes[estado] ?? '¡Hola $nombre! Te escribimos de Nudra. 🥗';
    final encoded = Uri.encodeComponent(texto);
    final numCompleto = phone.startsWith('52') ? phone : '52$phone';
    html.window.open('https://wa.me/$numCompleto?text=$encoded', '_blank');
  }

  @override
  Widget build(BuildContext context) {
    final List<String> recetas = List<String>.from(pedido['recetas'] ?? []);
    final recetasText = recetas.isEmpty
        ? '—'
        : recetas.length <= 2
            ? recetas.join(' · ')
            : '${recetas.take(2).join(' · ')} y ${recetas.length - 2} más';

    final entrega = pedido['entrega'] as Map? ?? {};
    final fecha = entrega['fecha'] ?? '';
    final horario = entrega['horario'] ?? '';
    final estado = pedido['estado'] ?? 'en_revision';
    final color = estadoColor(estado);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withOpacity(0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.person_outline, size: 16, color: AppColors.secondaryText),
                const SizedBox(width: 6),
                Expanded(
                  child: FutureBuilder<String>(
                    future: userService.getUserName(pedido['userId'] ?? ''),
                    builder: (_, snap) => Text(
                      snap.data ?? 'Cargando...',
                      style: const TextStyle(fontSize: 13, color: AppColors.secondaryText),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                // WhatsApp
                if ((userPhone ?? '').isNotEmpty)
                  FutureBuilder<String>(
                    future: userService.getUserName(pedido['userId'] ?? ''),
                    builder: (_, snap) => IconButton(
                      icon: const Icon(Icons.message, size: 18, color: Color(0xFF25D366)),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'WhatsApp',
                      onPressed: () => _openWhatsApp(snap.data ?? 'Cliente', estado),
                    ),
                  ),
                IconButton(
                  icon: const Icon(Icons.open_in_new, size: 18, color: AppColors.primaryAccent),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Ver detalles',
                  onPressed: onTap,
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: onDelete,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Semana: ${pedido['semana'] ?? '—'}',
              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 14),
            ),
            const SizedBox(height: 6),
            Text(recetasText, style: const TextStyle(fontSize: 13, color: AppColors.secondaryText), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.local_shipping, size: 13, color: AppColors.secondaryText),
                const SizedBox(width: 4),
                Text('$fecha  $horario', style: const TextStyle(fontSize: 12, color: AppColors.secondaryText)),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(color: color.withOpacity(0.5)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButton<String>(
                value: estado,
                isExpanded: true,
                underline: const SizedBox(),
                style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold),
                items: const [
                  DropdownMenuItem(value: 'pendiente_pago', child: Text('💳 Pago pendiente')),
                  DropdownMenuItem(value: 'en_revision',    child: Text('⏳ En revisión')),
                  DropdownMenuItem(value: 'confirmado',     child: Text('✅ Confirmado')),
                  DropdownMenuItem(value: 'en_camino',      child: Text('🚚 En camino')),
                  DropdownMenuItem(value: 'entregado',      child: Text('📦 Entregado')),
                  DropdownMenuItem(value: 'cancelado',      child: Text('❌ Cancelado')),
                ],
                onChanged: (v) { if (v != null && v != estado) onEstadoChanged(v); },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
