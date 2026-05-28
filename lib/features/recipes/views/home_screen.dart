import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/user_service.dart';
import '../../../core/services/pedido_service.dart';
import '../../../core/services/recipe_service.dart';
import '../../../core/providers/recipe_selection_provider.dart';
import '../../../core/widgets/blob_decoration.dart';
import '../../../core/services/functions_service.dart';
import '../../../core/services/chat_service.dart';
import '../../../core/widgets/whatsapp_banner.dart';
import '../../user/views/profile_screen.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'recipe_selection_screen.dart';
import 'recipe_detail_screen.dart';
import 'kit_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _isLoading = true;
  String _userName = 'Usuario';
  String _perfilActivo = 'Saludable';
  String _porciones = '2';
  String? _telefono;
  Map<String, dynamic>? _pedidoActivo;
  Map<String, dynamic>? _ultimoPedido;
  Map<String, dynamic>? _pedidoPendientePago;
  List<Map<String, dynamic>> _sugeridas = [];

  @override
  void initState() {
    super.initState();
    _checkStripeReturn(); // detectar retorno automático de Stripe (?pago=ok)
    _loadData();
  }

  /// Si payment.html redirigió de vuelta con ?pago=ok&pedido=ID, confirmar el
  /// pedido automáticamente usando el ID directo (más confiable que buscar por
  /// estado, especialmente si hay múltiples pedidos).
  void _checkStripeReturn() {
    try {
      final uri = Uri.parse(html.window.location.href);
      if (uri.queryParameters['pago'] == 'ok') {
        final pedidoId = uri.queryParameters['pedido'];
        // NOTA: no llamar history.replaceState aquí. En iOS PWA, replaceState
        // en initState puede interrumpir el compositor de WebKit y congelar Flutter.
        // Los parámetros en la URL son inofensivos; el splash ya los maneja también.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _autoConfirmarPago(pedidoId);
        });
      }
    } catch (_) {}
  }

  Future<void> _autoConfirmarPago(String? pedidoId) async {
    try {
      String? idToConfirm = pedidoId;

      // Si no llegó el ID en la URL (caso raro), buscar por estado como fallback
      if (idToConfirm == null || idToConfirm.isEmpty) {
        final user = ref.read(currentUserProvider);
        if (user == null) return;
        final pedido = await PedidoService().getPedidoPendientePago(user.uid);
        idToConfirm = pedido?['id'] as String?;
      }

      if (idToConfirm == null || !mounted) return;
      await PedidoService().actualizarPedido(idToConfirm, {'estado': 'en_revision'});
      _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Pago recibido! Tu pedido está en revisión.'),
          backgroundColor: AppColors.primaryAccent,
        ),
      );
    } catch (_) {}
  }

  Future<void> _mostrarDialogPagoPendiente(Map<String, dynamic> pedido) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Pago pendiente',
            style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.bold)),
        content: const Text(
          'Tienes un kit armado con pago pendiente.\n\n¿Ya completaste el pago o necesitas hacerlo ahora?',
        ),
        actions: [
          // Cancelar el pedido
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await PedidoService().actualizarPedido(pedido['id'], {'estado': 'cancelado'});
              _loadData();
            },
            child: const Text('Cancelar pedido', style: TextStyle(color: Colors.red)),
          ),
          // Ir a pagar — navega a payment.html en el mismo origen
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                final clientSecret = await FunctionsService.crearPagoIntent(pedido['id'] as String);
                final pedidoId = pedido['id'] as String;
                html.window.location.href =
                    '/payment.html?cs=${Uri.encodeComponent(clientSecret)}&pedido=${Uri.encodeComponent(pedidoId)}';
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Error al iniciar el pago. Intenta de nuevo.')));
                }
              }
            },
            child: const Text('Ir a pagar', style: TextStyle(color: AppColors.secondaryText)),
          ),
          // Ya pagué — actualizar estado directamente
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await PedidoService().actualizarPedido(pedido['id'], {'estado': 'en_revision'});
              _loadData();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('¡Listo! Tu pedido está en revisión.')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryAccent,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            child: const Text('Ya pagué ✓',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  /// Envía el mensaje de bienvenida al chat si el usuario no tiene mensajes previos.
  /// Al crearlo con isAdmin:true, unreadUser se incrementa y el badge aparece en el AppBar.
  Future<void> _enviarBienvenidaChatSiEsNuevo(String userId, String nombre) async {
    try {
      final chatService = ChatService();
      final msgs = await chatService.messagesStream(userId).first;
      if (msgs.docs.isEmpty) {
        final primerNombre = nombre.split(' ').first;
        await chatService.sendMessage(
          userId: userId,
          text: '¡Hola, $primerNombre! 👋 Bienvenido al chat de soporte de Nudra.\n\n'
              'Estamos aquí para ayudarte con cualquier duda sobre tu kit, '
              'pedido o recetas. ¡Escríbenos cuando quieras!',
          isAdmin: true,
          senderName: 'Nudra',
        );
      }
    } catch (_) {}
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  Future<void> _loadData() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    try {
      // Lanzar todas las queries en paralelo para reducir el tiempo en _isLoading.
      // En iOS PWA cada round-trip secuencial es una ventana donde rAF puede pausarse.
      final profileFuture = UserService().getUserProfile(user.uid);
      final pedidoFuture = PedidoService().getPedidoActivo(user.uid);
      final pedidoPendienteFuture = PedidoService().getPedidoPendientePago(user.uid);
      final recetasFuture = RecipeService().getRecetasActivas();

      final profile = await profileFuture;

      Map<String, dynamic>? pedido;
      try {
        pedido = await pedidoFuture;
      } catch (e) {
        debugPrint('Error cargando pedido: $e');
      }

      Map<String, dynamic>? ultimo;
      if (pedido == null) {
        ultimo = await PedidoService().getUltimoPedido(user.uid);
      }

      final pedidoPendiente = await pedidoPendienteFuture;
      final recetas = await recetasFuture;

      // Enviar mensaje de bienvenida al chat si es la primera vez del usuario.
      // Se hace aquí (no en chat_screen) para que el badge aparezca ANTES de abrir el chat.
      _enviarBienvenidaChatSiEsNuevo(user.uid, profile?['name'] ?? 'Usuario');

      // Mapear perfilActivo → dietType del esquema de Firestore
      final dietTypeMap = {
        'Saludable':       'balanceado',
        'Alto en proteína':'alto-proteina',
        'Vegetariano':     'vegetariano',
      };
      final dietType = dietTypeMap[profile?['perfilActivo']] ?? 'balanceado';

      // Alérgenos activos del perfil
      final restricciones = (profile?['restricciones'] as Map?)?.cast<String, dynamic>() ?? {};
      final alergenosActivos = restricciones.entries
          .where((e) => e.value == true)
          .map((e) => e.key)
          .toSet();

      // 1. Filtrar por dieta del usuario, excluyendo alérgenos
      var sugeridas = recetas.where((r) {
        final alergenos = List<String>.from(r['alergenos'] ?? []);
        final tieneAlergeno = alergenos.any((a) => alergenosActivos.contains(a));
        return r['dietType'] == dietType && !tieneAlergeno;
      }).take(3).toList();

      // 2. Si no hay suficientes del dietType, completar con otras sin alérgenos
      if (sugeridas.length < 3) {
        final extras = recetas.where((r) {
          if (sugeridas.any((s) => s['id'] == r['id'])) return false;
          final alergenos = List<String>.from(r['alergenos'] ?? []);
          return !alergenos.any((a) => alergenosActivos.contains(a));
        }).take(3 - sugeridas.length).toList();
        sugeridas = [...sugeridas, ...extras];
      }

      if (mounted) {
        setState(() {
          _userName = _capitalize(profile?['name']?.split(' ')[0] ?? 'Usuario');
          _perfilActivo = profile?['perfilActivo'] ?? 'Saludable';
          _porciones = profile?['porciones'] ?? '2';
          _telefono = profile?['telefono'] as String?;
          _pedidoActivo = pedido;
          _ultimoPedido = ultimo;
          _pedidoPendientePago = pedidoPendiente;
          _sugeridas = sugeridas;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error en _loadData: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Color _estadoColor(String estado) {
    switch (estado) {
      case 'en_revision': return const Color(0xFFF5A623);
      case 'confirmado': return const Color(0xFF1D9E75);
      case 'en_camino': return Colors.blue;
      case 'entregado': return Colors.grey;
      default: return Colors.grey;
    }
  }

  String _estadoLabel(String estado) {
    switch (estado) {
      case 'en_revision': return '⏳ En revisión';
      case 'confirmado': return '✅ Confirmado';
      case 'en_camino': return '🚚 En camino';
      case 'entregado': return '📦 Entregado';
      default: return estado;
    }
  }

  String _mensajeBienvenida(String estado) {
    switch (estado) {
      case 'en_revision': return '🔍 Estamos revisando tu pedido.';
      case 'confirmado': return '✅ Tu Nudra está confirmada.';
      case 'en_camino': return '🚚 ¡Tu Nudra está en camino!';
      case 'entregado': return '📦 Tu Nudra fue entregada. ¿La disfrutaste?';
      default: return '¿Qué cocinamos esta semana?';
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

    bool isSinPedido = _pedidoActivo == null &&
        _pedidoPendientePago == null &&
        (_ultimoPedido == null || _ultimoPedido!['estado'] != 'entregado');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          if (isSinPedido) ...[
            const BlobDecoration(
              opacity: 0.2,
              alignment: Alignment.topRight,
              size: 260,
              imageUrl: 'https://images.unsplash.com/photo-1490645935967-10de6ba17061?auto=format&fit=crop&w=500&q=60',
            ),
            const BlobDecoration(
              opacity: 0.18,
              alignment: Alignment.bottomLeft,
              size: 160,
              imageUrl: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=500&q=60',
            ),
          ] else ...[
            const BlobDecoration(
              opacity: 0.15,
              alignment: Alignment.topRight,
              size: 220,
              imageUrl: 'https://images.unsplash.com/photo-1490645935967-10de6ba17061?auto=format&fit=crop&w=500&q=60',
            ),
            const BlobDecoration(
              opacity: 0.12,
              alignment: Alignment.bottomLeft,
              size: 140,
              imageUrl: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=500&q=60',
            ),
          ],
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: _buildBodyContent(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyContent() {
    final banner = WhatsAppBanner(
      telefono: _telefono,
      onAgregar: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfileScreen()),
      ).then((_) => _loadData()),
    );

    if (_pedidoActivo != null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        banner,
        _buildEstadoConPedido(),
      ]);
    } else if (_pedidoPendientePago != null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        banner,
        _buildEstadoPagoPendiente(),
      ]);
    } else if (_ultimoPedido != null && _ultimoPedido!['estado'] == 'entregado') {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        banner,
        _buildEstadoEntregado(),
      ]);
    } else {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        banner,
        _buildEstadoSinPedido(),
      ]);
    }
  }

  /// Pantalla de pago pendiente: el kit está guardado pero falta completar el pago.
  Widget _buildEstadoPagoPendiente() {
    final pedido = _pedidoPendientePago!;
    final recetas = List<String>.from(pedido['recetas'] ?? []);
    final porciones = pedido['porciones'] ?? '2';
    final total = pedido['total'] as int? ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero
        Container(
          height: 160,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primaryDark, Color(0xFF2D6A54)],
            ),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Hola, $_userName 👋',
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Tu kit está listo,\nsolo falta completar el pago.',
                  style: TextStyle(color: AppColors.mint, fontSize: 14)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Tarjeta de pago pendiente
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.cta, width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.payment_rounded, color: AppColors.cta, size: 24),
                    SizedBox(width: 10),
                    Text('Pago pendiente',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primaryDark)),
                  ],
                ),
                const SizedBox(height: 12),
                // Recetas del pedido
                ...recetas.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(children: [
                    const Icon(Icons.restaurant_menu, size: 14, color: AppColors.secondaryText),
                    const SizedBox(width: 6),
                    Expanded(child: Text(r, style: const TextStyle(fontSize: 13, color: AppColors.primaryDark))),
                  ]),
                )),
                const SizedBox(height: 12),
                Row(children: [
                  _buildInfoChip('$porciones personas', false),
                  const SizedBox(width: 8),
                  _buildInfoChip('\$$total MXN', true),
                ]),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _mostrarDialogPagoPendiente(pedido),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.cta,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Completar pago',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        // Recetas sugeridas también aquí
        const Text('Recetas sugeridas para ti',
            style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 18)),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildEstadoSinPedido() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero card con imagen de fondo
        Container(
          height: 180,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            image: const DecorationImage(
              image: NetworkImage('https://images.unsplash.com/photo-1490645935967-10de6ba17061?auto=format&fit=crop&w=800&q=60'),
              fit: BoxFit.cover,
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  AppColors.primaryDark.withOpacity(0.85),
                  Colors.transparent,
                ],
              ),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Hola, $_userName 👋',
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('¿Qué cocinamos\nesta semana?',
                  style: TextStyle(color: AppColors.mint, fontSize: 14)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Chips de perfil
        Row(children: [
          _buildInfoChip(_perfilActivo, true),
          const SizedBox(width: 8),
          _buildInfoChip('$_porciones personas', false),
        ]),
        const SizedBox(height: 24),
        // CTA card
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.primaryAccent, width: 2)),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(children: [
              const Icon(Icons.shopping_bag_outlined, color: AppColors.primaryAccent, size: 48),
              const SizedBox(height: 12),
              const Text('Tu primera Nudra está a un paso',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16), textAlign: TextAlign.center),
              const SizedBox(height: 4),
              const Text('Elige tus recetas y recíbelas en casa.',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 13), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const RecipeSelectionScreen()))
                    .then((_) => _loadData()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.cta,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text('Armar mi kit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 32),
        const Text('Recetas sugeridas para ti',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 18)),
        const SizedBox(height: 16),
        ..._sugeridas.map((r) => Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: GestureDetector(
            onTap: () async {
              final selectedId = await Navigator.push<String>(
                context,
                MaterialPageRoute(builder: (_) => RecipeDetailScreen(receta: r)),
              );
              if (selectedId != null && mounted) {
                preselectedRecipeNotifier.value = selectedId;
              }
            },
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(
                    imageUrl: r['imagenUrl'] ?? '',
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(color: AppColors.borderInactive, width: 80, height: 80),
                    errorWidget: (context, url, err) => Container(color: AppColors.borderInactive, width: 80, height: 80, child: const Icon(Icons.error)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r['titulo'] ?? 'Sin nombre', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                      const SizedBox(height: 4),
                      Text('${(r['tiempoPrepMin'] as int? ?? 0) + (r['tiempoCoccionMin'] as int? ?? 0)} min', style: const TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                      const SizedBox(height: 4),
                      TextButton(
                        onPressed: () async {
                          final selectedId = await Navigator.push<String>(
                            context,
                            MaterialPageRoute(builder: (_) => RecipeDetailScreen(receta: r)),
                          );
                          if (selectedId != null && mounted) {
                            preselectedRecipeNotifier.value = selectedId;
                          }
                        },
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('Ver más →',
                          style: TextStyle(
                            color: AppColors.primaryAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        )),
      ],
    );
  }

  Widget _buildEstadoConPedido() {
    final estado = _pedidoActivo!['estado'] as String;
    final recetas = List<String>.from(_pedidoActivo!['recetas'] ?? []);
    final entrega = _pedidoActivo!['entrega'] as Map<String, dynamic>;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Hola, $_userName',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.primaryDark),
        ),
        const SizedBox(height: 8),
        Text(
          _mensajeBienvenida(estado),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _estadoColor(estado).withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _estadoColor(estado)),
            ),
            child: Text(_estadoLabel(estado), style: TextStyle(color: _estadoColor(estado), fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ),
        const SizedBox(height: 24),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.borderInactive)),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.shopping_basket, color: AppColors.primaryDark),
                    const SizedBox(width: 8),
                    Text(
                      'Kit Semanal',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                    ),
                    const Spacer(),
                    Text('${recetas.length} Recetas', style: const TextStyle(color: AppColors.secondaryText)),
                  ],
                ),
                const SizedBox(height: 16),
                ...recetas.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, color: AppColors.primaryAccent, size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text(r, style: const TextStyle(fontWeight: FontWeight.w500))),
                    ],
                  ),
                )),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => KitDetailScreen(pedido: _pedidoActivo!)));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.0),
                    child: Text('Ver Kit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.borderInactive)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.local_shipping, color: AppColors.primaryDark),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Próxima entrega', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                      const SizedBox(height: 4),
                      Text('${entrega['fecha']} • ${entrega['horario']}', style: const TextStyle(color: AppColors.secondaryText, fontSize: 13)),
                      Text('${entrega['zona']}', style: const TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEstadoEntregado() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '¿Listo para la siguiente semana, $_userName?',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.primaryDark, fontSize: 24),
        ),
        const SizedBox(height: 24),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.borderInactive)),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                const Icon(Icons.inventory_2, color: AppColors.primaryAccent, size: 48),
                const SizedBox(height: 16),
                const Text('Tu menú de la semana pasada fue entregado.', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primaryDark)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RecipeSelectionScreen()),
                    ).then((_) => _loadData());
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.cta,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Armar mi nuevo kit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoChip(String text, bool isHighlight) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isHighlight ? AppColors.mint.withOpacity(0.3) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: isHighlight ? null : Border.all(color: AppColors.borderInactive),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isHighlight ? AppColors.primaryDark : AppColors.secondaryText,
          fontSize: 12,
          fontWeight: isHighlight ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }
}
