import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import '../../../core/theme/app_colors.dart';
import '../../../core/services/pedido_service.dart';
import '../../../core/services/user_service.dart';

/// Pantalla de detalle de un pedido para el panel de administración.
/// Muestra toda la información del pedido y permite cambiar su estado.
class AdminPedidoDetailScreen extends StatefulWidget {
  final Map<String, dynamic> pedido;

  const AdminPedidoDetailScreen({super.key, required this.pedido});

  @override
  State<AdminPedidoDetailScreen> createState() => _AdminPedidoDetailScreenState();
}

class _AdminPedidoDetailScreenState extends State<AdminPedidoDetailScreen> {
  late Map<String, dynamic> _pedido;
  Map<String, dynamic>? _userProfile;
  bool _loadingUser = true;
  bool _savingEstado = false;

  final PedidoService _pedidoService = PedidoService();
  final UserService _userService = UserService();

  @override
  void initState() {
    super.initState();
    _pedido = Map<String, dynamic>.from(widget.pedido);
    _loadUser();
  }

  Future<void> _loadUser() async {
    final uid = _pedido['userId'] as String? ?? '';
    if (uid.isEmpty) { setState(() => _loadingUser = false); return; }
    final profile = await _userService.getUserProfile(uid);
    if (mounted) setState(() { _userProfile = profile; _loadingUser = false; });
  }

  Future<void> _cambiarEstado(String nuevoEstado) async {
    setState(() => _savingEstado = true);
    await _pedidoService.actualizarPedido(_pedido['id'], {'estado': nuevoEstado});
    if (mounted) setState(() { _pedido['estado'] = nuevoEstado; _savingEstado = false; });
  }

  void _openWhatsApp() {
    final phone = ((_userProfile?['telefono'] as String?) ?? '').replaceAll(RegExp(r'\D'), '');
    if (phone.isEmpty) return;
    final nombre = (_userProfile?['name'] as String?) ?? 'Cliente';
    final estado = _pedido['estado'] as String? ?? '';
    final mensajes = {
      'en_revision':    '¡Hola $nombre! 👋 Recibimos tu pedido de Nudra y está en revisión. Te confirmamos en breve. 🥗',
      'confirmado':     '¡Hola $nombre! ✅ Tu pedido de Nudra ha sido confirmado. Prepárate para cocinar rico esta semana. 🍳',
      'en_camino':      '¡Hola $nombre! 🚚 Tu kit de Nudra está en camino. ¡Ya casi llega! 📦',
      'entregado':      '¡Hola $nombre! 📦 Tu kit de Nudra fue entregado. ¡Buen provecho! 😊',
      'cancelado':      '¡Hola $nombre! Lamentamos informarte que tu pedido fue cancelado. Contáctanos para más información.',
      'pendiente_pago': '¡Hola $nombre! Notamos que tu pedido quedó pendiente de pago. ¿Podemos ayudarte? 💳',
    };
    final texto = mensajes[estado] ?? '¡Hola $nombre! Te escribimos de Nudra. 🥗';
    final numCompleto = phone.startsWith('52') ? phone : '52$phone';
    html.window.open('https://wa.me/$numCompleto?text=${Uri.encodeComponent(texto)}', '_blank');
  }

  Color _estadoColor(String estado) {
    switch (estado) {
      case 'pendiente_pago': return Colors.orange.shade700;
      case 'en_revision':    return AppColors.cta;
      case 'confirmado':     return AppColors.primaryAccent;
      case 'en_camino':      return Colors.blue;
      case 'entregado':      return Colors.grey;
      case 'cancelado':      return Colors.red;
      default:               return Colors.grey;
    }
  }

  // ── Secciones ──────────────────────────────────────────────────────────────

  Widget _sectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primaryAccent),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primaryDark)),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.secondaryText)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 13, color: AppColors.primaryDark, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderInactive),
      ),
      child: child,
    );
  }

  // ── Estado ─────────────────────────────────────────────────────────────────

  Widget _buildEstadoSection() {
    final estado = _pedido['estado'] as String? ?? 'en_revision';
    final color = _estadoColor(estado);
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Estado del pedido', Icons.assignment_outlined),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: color.withValues(alpha: 0.5)),
                    borderRadius: BorderRadius.circular(10),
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
                    onChanged: _savingEstado
                        ? null
                        : (v) { if (v != null && v != estado) _cambiarEstado(v); },
                  ),
                ),
              ),
              if (_savingEstado) ...[
                const SizedBox(width: 12),
                const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryAccent)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // ── Cliente ────────────────────────────────────────────────────────────────

  Widget _buildClienteSection() {
    final nombre  = _userProfile?['name']     as String? ?? '—';
    final email   = _userProfile?['email']    as String? ?? '—';
    final telefono = _userProfile?['telefono'] as String? ?? '';
    final perfil  = _userProfile?['perfilActivo'] as String? ?? '';
    final porciones = _userProfile?['porciones'] as String? ?? '';

    final restricciones = (_userProfile?['restricciones'] as Map?)?.cast<String, dynamic>() ?? {};
    final activas = restricciones.entries.where((e) => e.value == true).map((e) {
      const nombres = {'lacteos': 'Lácteos', 'gluten': 'Gluten', 'mariscos': 'Mariscos', 'nueces': 'Nueces', 'azucar': 'Azúcar'};
      return nombres[e.key] ?? e.key;
    }).toList();

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _sectionHeader('Cliente', Icons.person_outline)),
              if (telefono.isNotEmpty)
                TextButton.icon(
                  onPressed: _openWhatsApp,
                  icon: const Icon(Icons.message, size: 16, color: Color(0xFF25D366)),
                  label: const Text('WhatsApp', style: TextStyle(color: Color(0xFF25D366), fontSize: 12, fontWeight: FontWeight.bold)),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                ),
            ],
          ),
          if (_loadingUser)
            const Center(child: Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryAccent),
            ))
          else ...[
            _infoRow('Nombre', nombre),
            _infoRow('Email', email),
            if (telefono.isNotEmpty) _infoRow('Teléfono', telefono),
            if (perfil.isNotEmpty) _infoRow('Perfil', perfil),
            if (porciones.isNotEmpty) _infoRow('Porciones habituales', porciones),
            if (activas.isNotEmpty) _infoRow('Sin', activas.join(', ')),
          ],
        ],
      ),
    );
  }

  // ── Recetas ────────────────────────────────────────────────────────────────

  Widget _buildRecetasSection() {
    final recetas = List<String>.from(_pedido['recetas'] ?? []);
    final imagenes = List<String>.from(_pedido['recetasImagenes'] ?? []);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Recetas (${recetas.length})', Icons.restaurant_menu_outlined),
          if (recetas.isEmpty)
            const Text('—', style: TextStyle(color: AppColors.secondaryText))
          else
            ...List.generate(recetas.length, (i) {
              final img = imagenes.length > i ? imagenes[i] : '';
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: img.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: img, width: 44, height: 44, fit: BoxFit.cover,
                              placeholder: (_, __) => Container(width: 44, height: 44, color: AppColors.borderInactive),
                              errorWidget: (_, __, ___) => Container(
                                width: 44, height: 44, color: AppColors.borderInactive,
                                child: const Icon(Icons.restaurant, size: 20, color: AppColors.secondaryText),
                              ),
                            )
                          : Container(
                              width: 44, height: 44, color: AppColors.borderInactive,
                              child: const Icon(Icons.restaurant, size: 20, color: AppColors.secondaryText),
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(recetas[i], style: const TextStyle(fontSize: 13, color: AppColors.primaryDark)),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // ── Entrega ────────────────────────────────────────────────────────────────

  Widget _buildEntregaSection() {
    final entrega  = (_pedido['entrega'] as Map?)?.cast<String, dynamic>() ?? {};
    final fecha    = entrega['fecha']   as String? ?? '—';
    final horario  = entrega['horario'] as String? ?? '—';
    final zona     = entrega['zona']    as String? ?? '—';
    final notas    = entrega['notas']   as String? ?? '';
    final pedidoNotas = _pedido['notas'] as String? ?? '';

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Entrega', Icons.local_shipping_outlined),
          _infoRow('Fecha', fecha),
          _infoRow('Horario', horario),
          _infoRow('Zona', zona),
          if (notas.isNotEmpty) _infoRow('Notas entrega', notas),
          if (pedidoNotas.isNotEmpty) _infoRow('Notas pedido', pedidoNotas),
        ],
      ),
    );
  }

  // ── Resumen ────────────────────────────────────────────────────────────────

  Widget _buildResumenSection() {
    final porciones   = _pedido['porciones'] as String? ?? '—';
    final total       = _pedido['total'];
    final semana      = _pedido['semana'] as String? ?? '—';
    final creadoEn    = _pedido['creadoEn'];
    final pedidoId    = _pedido['id'] as String? ?? '—';

    final planNombres = {'2': 'Dúo', '3': 'Trío', '4': 'Cuarteto', '5': 'Familiar'};
    final planNombre  = planNombres[porciones] ?? 'Plan $porciones p';
    final numRecetas  = (List.from(_pedido['recetas'] ?? [])).length;

    String fechaCreado = '—';
    if (creadoEn != null) {
      try {
        // creadoEn puede ser Timestamp de Firestore
        final dt = creadoEn.toDate != null ? creadoEn.toDate() : DateTime.now();
        fechaCreado = '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
      } catch (_) {
        fechaCreado = creadoEn.toString();
      }
    }

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Resumen del pedido', Icons.receipt_outlined),
          _infoRow('Semana', semana),
          _infoRow('Plan', '$planNombre · $numRecetas recetas · $porciones porciones'),
          _infoRow('Total', total != null ? '\$$total MXN' : '—'),
          _infoRow('Creado', fechaCreado),
          const Divider(height: 20),
          Row(
            children: [
              const Text('ID:', style: TextStyle(fontSize: 11, color: AppColors.secondaryText)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(pedidoId, style: const TextStyle(fontSize: 11, color: AppColors.secondaryText, fontFamily: 'monospace')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final estado = _pedido['estado'] as String? ?? 'en_revision';
    final color = _estadoColor(estado);
    final semana = _pedido['semana'] as String? ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Detalle del pedido', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            if (semana.isNotEmpty)
              Text(semana, style: const TextStyle(color: AppColors.mint, fontSize: 12, fontWeight: FontWeight.normal)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: color.withValues(alpha: 0.5)),
                ),
                child: Text(
                  _estadoLabel(estado),
                  style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildEstadoSection(),
            _buildClienteSection(),
            _buildRecetasSection(),
            _buildEntregaSection(),
            _buildResumenSection(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  String _estadoLabel(String estado) {
    switch (estado) {
      case 'pendiente_pago': return '💳 Pago pendiente';
      case 'en_revision':    return '⏳ En revisión';
      case 'confirmado':     return '✅ Confirmado';
      case 'en_camino':      return '🚚 En camino';
      case 'entregado':      return '📦 Entregado';
      case 'cancelado':      return '❌ Cancelado';
      default:               return estado;
    }
  }
}
