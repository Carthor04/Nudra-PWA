import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/pedido_service.dart';
import '../../../core/services/recipe_service.dart';
import '../../../core/services/functions_service.dart';
import '../../../core/widgets/blob_decoration.dart';
import 'recipe_detail_screen.dart';
import 'recipe_selection_screen.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

class KitDetailScreen extends StatefulWidget {
  final Map<String, dynamic> pedido;

  const KitDetailScreen({super.key, required this.pedido});

  @override
  State<KitDetailScreen> createState() => _KitDetailScreenState();
}

class _KitDetailScreenState extends State<KitDetailScreen> {
  late Map<String, dynamic> _pedido;
  bool _loadingPago = false;

  @override
  void initState() {
    super.initState();
    _pedido = widget.pedido;
  }

  Future<void> _irAPagar() async {
    if (_loadingPago) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _loadingPago = true);
    try {
      final clientSecret = await FunctionsService.crearPagoIntent(_pedido['id'] as String);
      final pedidoId = _pedido['id'] as String;

      // Construir resumen del pedido para mostrarlo en la pantalla de pago
      final entrega = (_pedido['entrega'] as Map?)?.cast<String, dynamic>() ?? {};
      final resumen = {
        'recetas': List<String>.from(_pedido['recetas'] ?? []),
        'recetasImagenes': List<String>.from(_pedido['recetasImagenes'] ?? []),
        'porciones': _pedido['porciones'] ?? '2',
        'total': _pedido['total'],
        'semana': _pedido['semana'] ?? '',
        'entrega': {
          'fecha': entrega['fecha'] ?? '',
          'horario': entrega['horario'] ?? '',
          'zona': entrega['zona'] ?? '',
        },
      };

      // Guardar el client_secret de forma segura en sessionStorage — nunca en la URL.
      // sessionStorage es por pestaña y se limpia al cerrarla; payment.html lo lee y
      // lo elimina inmediatamente después de montarlo en Stripe Elements.
      html.window.sessionStorage['nudra_cs'] = clientSecret;
      html.window.sessionStorage['nudra_resumen'] = jsonEncode(resumen);

      // Navegar al checkout SIN exponer el secreto en la URL
      html.window.location.href = '/payment.html?pedido=${Uri.encodeComponent(pedidoId)}';
    } catch (e) {
      if (mounted) setState(() => _loadingPago = false);
      final msg = e.toString();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Error de pago: $msg'),
          duration: const Duration(seconds: 8),
        ),
      );
    }
  }

  Color _estadoColor(String estado) {
    switch (estado) {
      case 'pendiente_pago': return AppColors.cta;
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
      case 'pendiente_pago': return '💳 Pago pendiente';
      case 'en_revision': return '⏳ En revisión';
      case 'confirmado': return '✅ Confirmado';
      case 'en_camino': return '🚚 En camino';
      case 'entregado': return '📦 Entregado';
      case 'cancelado': return '❌ Cancelado';
      default: return estado;
    }
  }

  Widget _buildProgressBar(String estadoActual) {
    final pasos = ['en_revision', 'confirmado', 'en_camino', 'entregado'];
    final labels = ['En revisión', 'Confirmado', 'En camino', 'Entregado'];
    final iconos = [Icons.receipt_long, Icons.inventory_2, Icons.local_shipping, Icons.home];
    final indexActual = pasos.indexOf(estadoActual);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24.0),
      child: Row(
        children: List.generate(pasos.length * 2 - 1, (i) {
          if (i.isOdd) {
            // Línea conectora
            final lineIndex = i ~/ 2;
            final isCompleted = lineIndex < indexActual;
            return Expanded(
              child: Container(
                height: 2,
                color: isCompleted ? AppColors.primaryAccent : AppColors.borderInactive,
              ),
            );
          }
          final stepIndex = i ~/ 2;
          final isCompleted = stepIndex <= indexActual;
          final isCurrent = stepIndex == indexActual;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted ? AppColors.primaryAccent : AppColors.borderInactive,
                ),
                child: Icon(iconos[stepIndex], color: Colors.white, size: 20),
              ),
              const SizedBox(height: 4),
              Text(
                labels[stepIndex],
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  color: isCompleted ? AppColors.primaryDark : AppColors.secondaryText,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _resumenRow(String label, String value, {bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: isTotal ? AppColors.primaryDark : AppColors.secondaryText, fontWeight: isTotal ? FontWeight.bold : FontWeight.normal)),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: isTotal ? AppColors.primaryAccent : AppColors.primaryDark, fontSize: isTotal ? 16 : 14)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final estado = (_pedido['estado'] as String?) ?? 'pendiente_pago';
    final recetas = List<String>.from(_pedido['recetas'] ?? []);
    final recetasImagenes = List<String>.from(_pedido['recetasImagenes'] ?? []);
    final total = _pedido['total'];
    final porciones = _pedido['porciones'] as String? ?? '2';
    final entrega = (_pedido['entrega'] as Map?)?.cast<String, dynamic>() ?? {};

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Mi Kit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: AppColors.primaryDark, // Verde oscuro
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          const BlobDecoration(opacity: 0.12, alignment: Alignment.topRight, size: 180,
            imageUrl: 'https://images.unsplash.com/photo-1490645935967-10de6ba17061?auto=format&fit=crop&w=500&q=60'),
          const BlobDecoration(opacity: 0.10, alignment: Alignment.bottomLeft, size: 140,
            imageUrl: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=500&q=60'),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Semana: ${_pedido['semana'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _estadoColor(estado).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _estadoColor(estado)),
                  ),
                  child: Text(_estadoLabel(estado), style: TextStyle(color: _estadoColor(estado), fontWeight: FontWeight.bold, fontSize: 12)),
                )
              ],
            ),
            if (estado != 'pendiente_pago') _buildProgressBar(estado),
            // ── Banner de pago pendiente ─────────────────────────────────
            if (estado == 'pendiente_pago') ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cta.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cta, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.payment_rounded, color: AppColors.cta, size: 20),
                        SizedBox(width: 10),
                        Text('Pago pendiente',
                            style: TextStyle(
                                color: AppColors.cta,
                                fontWeight: FontWeight.bold,
                                fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tu kit está guardado. Completa el pago para confirmarlo.',
                      style: TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 13,
                          height: 1.4),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: _loadingPago ? null : _irAPagar,
                      icon: _loadingPago
                          ? const SizedBox(
                              width: 18, height: 18,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.payment_rounded, color: Colors.white, size: 18),
                      label: Text(
                          _loadingPago ? 'Preparando pago…' : 'Completar pago',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.cta,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Botón "Ya pagué" por si Stripe no regresa al PWA en iOS
                    OutlinedButton(
                      onPressed: () async {
                        await PedidoService().actualizarPedido(
                            _pedido['id'], {'estado': 'en_revision'});
                        if (mounted) {
                          setState(() => _pedido['estado'] = 'en_revision');
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text('¡Listo! Tu pedido está en revisión.')),
                          );
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        side: const BorderSide(color: AppColors.primaryAccent),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Ya pagué ✓',
                          style: TextStyle(
                              color: AppColors.primaryAccent,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ],
            // ── Info de revisión ─────────────────────────────────────────
            if (estado == 'en_revision') ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.mint.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.mint, width: 1),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: AppColors.primaryDark, size: 20),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Puedes modificar tu kit antes de que sea confirmado. Una vez confirmado no se podrán realizar cambios.',
                        style: TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            const Text('Tus recetas', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 18)),
            const SizedBox(height: 16),
            ...List.generate(recetas.length, (index) {
              final r = recetas[index];
              final img = recetasImagenes.length > index ? recetasImagenes[index] : '';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.borderInactive)),
                  child: ListTile(
                    leading: img.isNotEmpty 
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(
                            imageUrl: img, width: 40, height: 40, fit: BoxFit.cover,
                            placeholder: (context, url) => Container(color: AppColors.borderInactive, width: 40, height: 40),
                            errorWidget: (context, url, error) => const Icon(Icons.restaurant, color: AppColors.primaryAccent),
                          ),
                        )
                      : const Icon(Icons.restaurant, color: AppColors.primaryAccent),
                    title: Text(r, style: const TextStyle(fontSize: 14)),
                    trailing: const Icon(Icons.chevron_right, color: AppColors.secondaryText),
                    onTap: () async {
                      final nombreLimpio = r.replaceAll(RegExp(r'\s+x\d+$'), '');
                      final receta = await RecipeService().getRecetaPorNombre(nombreLimpio);
                      if (receta != null && mounted) {
                        Navigator.push(context,
                          MaterialPageRoute(builder: (_) => RecipeDetailScreen(receta: receta, showAddButton: false)));
                      }
                    },
                  ),
                ),
              );
            }),
            const SizedBox(height: 24),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.borderInactive)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Resumen', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 16)),
                    const Divider(height: 24),
                    _resumenRow('Porciones por receta', '$porciones'),
                    const SizedBox(height: 8),
                    _resumenRow('Total a pagar', '\$$total MXN', isTotal: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.borderInactive)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Entrega', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 16)),
                    const Divider(height: 24),
                    Row(
                      children: [
                        const Icon(Icons.local_shipping, color: AppColors.primaryDark),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${entrega['fecha'] ?? ''} • ${entrega['horario'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w500)),
                              Text('${entrega['zona'] ?? ''}', style: const TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                            ],
                          ),
                        )
                      ],
                    )
                  ],
                ),
              ),
            ),
            if (estado == 'en_revision') ...[
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const RecipeSelectionScreen()));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryAccent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Modificar kit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () async {
                  final motivoController = TextEditingController();
                  final confirmar = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('¿Cancelar tu kit?', style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.bold)),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('¿Estás seguro de que deseas cancelar tu kit? Esta acción no se puede deshacer.'),
                          const SizedBox(height: 16),
                          TextField(
                            controller: motivoController,
                            decoration: InputDecoration(
                              hintText: 'Motivo de cancelación (opcional)',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                            maxLines: 2,
                          ),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('No, mantener', style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.bold)),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Sí, cancelar', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  );
                  if (confirmar != true || !mounted) return;
                  final data = <String, dynamic>{'estado': 'cancelado'};
                  final motivo = motivoController.text.trim();
                  if (motivo.isNotEmpty) data['motivoCancelacion'] = motivo;
                  await PedidoService().actualizarPedido(_pedido['id'], data);
                  if (mounted) setState(() => _pedido['estado'] = 'cancelado');
                },
                child: const Text('Cancelar pedido', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
      ),
      ),
    ],
  ),
    );
  }
}
