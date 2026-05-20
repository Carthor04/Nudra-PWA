import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/decorative_corner_image.dart';
import '../../../core/services/recipe_service.dart';
import '../../../core/services/user_service.dart';
import '../../../core/services/pedido_service.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/recipe_selection_provider.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'recipe_detail_screen.dart';
import '../../../core/services/functions_service.dart';
import '../../user/views/profile_screen.dart';
import '../../../core/widgets/whatsapp_banner.dart';

void clearRecipeSelectionCache() {
  _RecipeSelectionScreenState.clearCache();
}

class RecipeSelectionScreen extends ConsumerStatefulWidget {
  final String? preselectedRecipeId;
  const RecipeSelectionScreen({super.key, this.preselectedRecipeId});

  @override
  ConsumerState<RecipeSelectionScreen> createState() => _RecipeSelectionScreenState();
}

class _RecipeSelectionScreenState extends ConsumerState<RecipeSelectionScreen> {
  String _selectedFilter = 'Todas';
  bool _isLoading = true;
  String? _horarioSeleccionado;
  DateTime? _fechaSeleccionada;
  int _requiredRecipes = 3;
  static List<Map<String, dynamic>> _cachedRecipes = [];
  static bool _initialized = false;

  // Restricciones del usuario para filtrar alérgenos
  Map<String, dynamic> _userRestricciones = {};
  // true si el usuario ya tiene domicilio registrado
  bool _hasDomicilio = false;
  // true si el usuario ya tiene teléfono registrado
  bool _hasTelefono = false;
  // teléfono del usuario (para el banner de WhatsApp)
  String? _telefono;

  static void clearCache() {
    _cachedRecipes.clear();
    _initialized = false;
  }

  int get _selectedCount =>
      _cachedRecipes.fold(0, (sum, r) => sum + (r['cantidad'] as int? ?? 0));

  String _semanaActual() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    final meses = ['Ene','Feb','Mar','Abr','May','Jun','Jul','Ago','Sep','Oct','Nov','Dic'];
    return '${monday.day} - ${sunday.day} ${meses[sunday.month - 1]}';
  }

  List<Map<String, dynamic>> get _filteredRecipes {
    switch (_selectedFilter) {
      case 'Vegetariano':
        return _cachedRecipes.where((r) => r['dietType'] == 'vegetariano').toList();
      case 'Saludable':
        return _cachedRecipes.where((r) => r['dietType'] == 'balanceado').toList();
      case 'Proteína':
        return _cachedRecipes.where((r) => r['dietType'] == 'alto-proteina').toList();
      case 'Rápidas':
        return _cachedRecipes.where((r) {
          final prep = r['tiempoPrepMin'] as int? ?? 99;
          final coccion = r['tiempoCoccionMin'] as int? ?? 99;
          return (prep + coccion) <= 25;
        }).toList();
      default:
        return _cachedRecipes;
    }
  }

  @override
  void initState() {
    super.initState();
    preselectedRecipeNotifier.addListener(_onPreselectedRecipe);
    // The notifier may have been set before this screen mounted (e.g. navigating
    // here from HomeScreen via LayoutWithNav tab switch). ValueNotifier listeners
    // only fire on change, not on registration, so we must check the current
    // value eagerly and handle it post-frame once the widget is fully mounted.
    if (preselectedRecipeNotifier.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onPreselectedRecipe();
      });
      _loadRequiredRecipes();
    } else if (!_initialized) {
      _loadRecetas();
      _loadRequiredRecipes();
    } else {
      setState(() => _isLoading = false);
      _loadRequiredRecipes();
    }
  }

  void _onPreselectedRecipe() {
    final id = preselectedRecipeNotifier.value;
    if (id != null && mounted) {
      // Recargar recetas con esta preseleccionada
      _cachedRecipes.clear();
      _initialized = false;
      _loadRecetasConPreseleccion(id);
      preselectedRecipeNotifier.value = null; // Limpiar después de usar
    }
  }

  Future<void> _loadRecetasConPreseleccion(String preselectedId) async {
    setState(() => _isLoading = true);
    final recetas = await RecipeService().getRecetasActivas();
    if (mounted) {
      setState(() {
        for (var r in recetas) {
          r['cantidad'] = r['id'] == preselectedId ? 1 : 0;
        }
        _cachedRecipes.clear();
        _cachedRecipes.addAll(recetas);
        _initialized = true;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    preselectedRecipeNotifier.removeListener(_onPreselectedRecipe);
    super.dispose();
  }

  Future<void> _loadRequiredRecipes() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final profile = await UserService().getUserProfile(user.uid);
    final dias = profile?['diasCocina'] ?? '3 días';
    final num = int.tryParse(dias.replaceAll(RegExp(r'[^0-9]'), '')) ?? 3;
    final restricciones = (profile?['restricciones'] as Map<String, dynamic>?) ?? {};
    final domicilio = (profile?['domicilio'] as Map<String, dynamic>?) ?? {};
    final hasDomicilio = (domicilio['calle'] ?? '').toString().trim().isNotEmpty;
    final telefono = (profile?['telefono'] ?? '').toString().trim();
    final hasTelefono = telefono.isNotEmpty;
    if (mounted) {
      setState(() {
        _requiredRecipes = num;
        _userRestricciones = restricciones;
        _hasDomicilio = hasDomicilio;
        _hasTelefono = hasTelefono;
        _telefono = telefono.isEmpty ? null : telefono;
      });
    }
  }

  /// Devuelve true si la receta contiene algún alérgeno activo del usuario.
  bool _recetaTieneAlergeno(Map<String, dynamic> recipe) {
    final alergenos = List<String>.from(recipe['alergenos'] ?? []);
    if (_userRestricciones['gluten'] == true && alergenos.contains('gluten')) return true;
    if (_userRestricciones['lacteos'] == true && alergenos.contains('lacteos')) return true;
    if (_userRestricciones['mariscos'] == true && alergenos.contains('mariscos')) return true;
    if (_userRestricciones['nueces'] == true && alergenos.contains('nueces')) return true;
    return false;
  }

  int _calcularTotal(String porciones, int dias) {
    final p = int.tryParse(porciones) ?? 2;
    const tabla = {
      2: {3: 699,  4: 879,  5: 1049},
      3: {3: 929,  4: 1169, 5: 1399},
      4: {3: 1149, 4: 1449, 5: 1729},
      5: {3: 1349, 4: 1699, 5: 2049},
    };
    return tabla[p]?[dias] ?? 699;
  }

  Future<void> _loadRecetas() async {
    final recetas = await RecipeService().getRecetasActivas();
    if (mounted) {
      setState(() {
        for (var r in recetas) {
          r['cantidad'] = 0;
        }
        if (widget.preselectedRecipeId != null) {
          for (var r in recetas) {
            if (r['id'] == widget.preselectedRecipeId) r['cantidad'] = 1;
          }
        }
        _cachedRecipes.clear();
        _cachedRecipes.addAll(recetas);
        _initialized = true;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        elevation: 0,
        centerTitle: true,
        title: Column(
          children: [
            const Text('Elige tus recetas', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            Text(_semanaActual(), style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13, fontWeight: FontWeight.normal)),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          const DecorativeCornerImage(
            imageUrl: 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=400',
          ),
          if (_isLoading)
            const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent))
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: WhatsAppBanner(
                    telefono: _telefono,
                    onAgregar: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProfileScreen(initialEditMode: true)),
                    ).then((_) => _loadRequiredRecipes()),
                  ),
                ),
                _buildProgressBar(),
                _buildFiltersBar(),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16.0),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.68,
                    ),
                    itemCount: _filteredRecipes.length,
                    itemBuilder: (context, index) {
                      return _buildRecipeCard(_filteredRecipes[index]);
                    },
                  ),
                ),
                _buildStickyBottomBar(),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    final count = _selectedCount;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$count de $_requiredRecipes recetas seleccionadas', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: count / _requiredRecipes.toDouble(),
              backgroundColor: AppColors.borderInactive,
              color: AppColors.primaryAccent,
              minHeight: 8,
            ),
          )
        ],
      ),
    );
  }

  Widget _buildFiltersBar() {
    final filters = ['Todas', 'Proteína', 'Vegetariano', 'Saludable', 'Rápidas'];
    return Container(
      height: 50,
      margin: const EdgeInsets.only(top: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = filter == _selectedFilter;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: Text(filter),
              selected: isSelected,
              onSelected: (val) {
                if (val) setState(() => _selectedFilter = filter);
              },
              backgroundColor: Colors.white,
              selectedColor: AppColors.primaryDark,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : AppColors.primaryDark,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              side: BorderSide(color: isSelected ? AppColors.primaryDark : AppColors.borderInactive),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCounterButton(IconData icon, VoidCallback? onTap) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: enabled ? AppColors.primaryAccent : AppColors.borderInactive,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, color: enabled ? Colors.white : Colors.white54, size: 16),
      ),
    );
  }

  Widget _buildRecipeCard(Map<String, dynamic> recipe) {
    int cantidad = recipe['cantidad'] as int? ?? 0;
    bool isSelected = cantidad > 0;
    bool isSuggested = recipe['sugerida'] ?? false;
    bool hasAllergen = _recetaTieneAlergeno(recipe);
    // Límite alcanzado: no se pueden agregar más recetas distintas
    bool atLimit = _selectedCount >= _requiredRecipes;
    bool blocked = atLimit && !isSelected; // bloqueada si el límite fue alcanzado y esta no está seleccionada

    return GestureDetector(
      onTap: blocked ? null : () {
        setState(() {
          recipe['cantidad'] = isSelected ? 0 : 1;
        });
      },
      child: Opacity(
        opacity: blocked ? 0.45 : (hasAllergen ? 0.65 : 1.0),
        child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primaryAccent : AppColors.borderInactive,
            width: isSelected ? 2 : 0.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                    child: CachedNetworkImage(
                      imageUrl: recipe['imagenUrl'] ?? '',
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(color: AppColors.background),
                      errorWidget: (context, url, error) => const Icon(Icons.error),
                    ),
                  ),
                  if (isSelected)
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.primaryAccent.withOpacity(0.8),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                      ),
                      child: const Center(
                        child: Icon(Icons.check_circle, color: Colors.white, size: 40),
                      ),
                    ),
                  if (isSuggested && !isSelected)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.cta,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text('Sugerida', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  if (hasAllergen)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.red.shade700,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.warning_amber_rounded, color: Colors.white, size: 10),
                            SizedBox(width: 3),
                            Text('Alérgeno', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () async {
                        final result = await Navigator.push<Map<String, dynamic>>(
                          context,
                          MaterialPageRoute(builder: (_) => RecipeDetailScreen(receta: recipe)),
                        );
                        if (result != null && mounted) {
                          final selectedId = result['id'] as String?;
                          final nota = result['nota'] as String?;
                          setState(() {
                            for (var r in _cachedRecipes) {
                              if (r['id'] == selectedId) {
                                final current = r['cantidad'] as int? ?? 0;
                                // Solo agregar si no se ha alcanzado el límite o ya estaba seleccionada
                                if (current == 0 && _selectedCount < _requiredRecipes) {
                                  r['cantidad'] = 1;
                                }
                                if (nota != null && nota.isNotEmpty) r['nota'] = nota;
                              }
                            }
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryDark.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text('Ver más', style: TextStyle(color: Colors.white, fontSize: 10)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe['titulo'] ?? 'Sin nombre',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 13),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _buildPill('${(recipe['tiempoPrepMin'] as int? ?? 0) + (recipe['tiempoCoccionMin'] as int? ?? 0)} min'),
                      const SizedBox(width: 4),
                      _buildPill('${recipe['caloriasXPorcion'] ?? ''} kcal'),
                    ],
                  ),
                  if (isSelected) ...[
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () {}, // absorber tap para no deseleccionar
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildCounterButton(Icons.remove, () {
                            setState(() {
                              recipe['cantidad'] = cantidad > 1 ? cantidad - 1 : 0;
                            });
                          }),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              '$cantidad',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryDark,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          _buildCounterButton(Icons.add, atLimit ? null : () {
                            setState(() => recipe['cantidad'] = cantidad + 1);
                          }),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      ), // Opacity
    );
  }

  Widget _buildPill(String text) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.borderInactive.withOpacity(0.3),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(text, style: const TextStyle(color: AppColors.secondaryText, fontSize: 10)),
    );
  }

  Widget _buildStickyBottomBar() {
    final count = _selectedCount;
    bool canConfirm = count >= _requiredRecipes;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.borderInactive, width: 0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$count/$_requiredRecipes recetas',
            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 16),
          ),
          ElevatedButton(
            onPressed: canConfirm ? () async {
              // Verificar que el usuario tenga domicilio registrado
              if (!_hasDomicilio) {
                if (!mounted) return;
                await _mostrarFormularioDireccion(context);
                // Recargar para saber si ya guardó la dirección
                await _loadRequiredRecipes();
                if (!_hasDomicilio) return; // Sigue sin dirección, no continuar
              }

              final entrega = await _seleccionarEntrega(context);
              if (entrega == null) return;

              final user = ref.read(currentUserProvider);
              if (user == null) return;

              final selectedRecipesData = _cachedRecipes
                  .where((r) => (r['cantidad'] as int? ?? 0) > 0)
                  .toList();

              final recetasNombres = selectedRecipesData.map((r) {
                final nombre = r['titulo']?.toString() ?? '';
                final cant = r['cantidad'] as int? ?? 1;
                return cant > 1 ? '$nombre x$cant' : nombre;
              }).toList();
              final recetasImagenes = selectedRecipesData.map((r) => r['imagenUrl']?.toString() ?? '').toList();

              final userProfile = await UserService().getUserProfile(user.uid);
              final porciones = userProfile?['porciones'] ?? '2';
              final total = _calcularTotal(porciones, _requiredRecipes);

              // 1. Crear el pedido en Firestore (estado: pendiente_pago)
              final pedidoId = await PedidoService().crearPedido(
                userId: user.uid,
                recetas: recetasNombres,
                recetasImagenes: recetasImagenes,
                porciones: porciones,
                total: total,
                entrega: entrega,
              );

              // Limpiar cache de selección
              clearRecipeSelectionCache();
              if (!mounted) return;

              // Guardar referencia al messenger antes del salto async
              final messenger = ScaffoldMessenger.of(context);

              // 2. Llamar a Cloud Function para obtener el clientSecret de Stripe
              try {
                final clientSecret = await FunctionsService.crearPagoIntent(pedidoId);
                // 3. Navegar a payment.html (mismo origen → no hay freeze en iOS PWA)
                html.window.location.href =
                    '/payment.html?cs=${Uri.encodeComponent(clientSecret)}&pedido=${Uri.encodeComponent(pedidoId)}';
              } catch (e) {
                final msg = e.toString();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Error de pago: $msg\n\nTu kit fue guardado — complétalo desde Mis Kits.'),
                    duration: const Duration(seconds: 8),
                  ),
                );
              }
            } : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: canConfirm ? AppColors.cta : AppColors.borderInactive,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Confirmar kit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  /// Muestra un BottomSheet con el formulario de dirección sin salir de la pantalla.
  /// El kit seleccionado se conserva intacto.
  Future<void> _mostrarFormularioDireccion(BuildContext context) async {
    final calleCtrl   = TextEditingController();
    final numCtrl     = TextEditingController();
    final coloniaCtrl = TextEditingController();
    final cpCtrl      = TextEditingController();
    final ciudadCtrl  = TextEditingController();
    bool saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (_, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 24, right: 24, top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.home_outlined, color: AppColors.primaryAccent),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text('Agrega tu dirección de entrega',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.secondaryText),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text('Necesaria para coordinar la entrega de tu kit.',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 13)),
                const SizedBox(height: 16),
                _fieldSheet('Calle', calleCtrl),
                const SizedBox(height: 10),
                _fieldSheet('Número exterior', numCtrl, type: TextInputType.number),
                const SizedBox(height: 10),
                _fieldSheet('Colonia', coloniaCtrl),
                const SizedBox(height: 10),
                _fieldSheet('Código postal', cpCtrl, type: TextInputType.number),
                const SizedBox(height: 10),
                _fieldSheet('Ciudad', ciudadCtrl),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: saving ? null : () async {
                    if (calleCtrl.text.trim().isEmpty || coloniaCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Calle y colonia son obligatorias.')));
                      return;
                    }
                    setSheet(() => saving = true);
                    final user = ref.read(currentUserProvider);
                    if (user != null) {
                      await UserService().updateUserProfile(user.uid, {
                        'domicilio': {
                          'calle':   calleCtrl.text.trim(),
                          'numExt':  numCtrl.text.trim(),
                          'colonia': coloniaCtrl.text.trim(),
                          'cp':      cpCtrl.text.trim(),
                          'ciudad':  ciudadCtrl.text.trim(),
                        },
                      });
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.cta,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: saving
                    ? const SizedBox(height: 18, width: 18,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Guardar dirección',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );

    calleCtrl.dispose(); numCtrl.dispose(); coloniaCtrl.dispose();
    cpCtrl.dispose(); ciudadCtrl.dispose();
  }

  Widget _fieldSheet(String label, TextEditingController ctrl,
      {TextInputType type = TextInputType.text}) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  Future<Map<String, String>?> _seleccionarEntrega(BuildContext context) async {
    setState(() {
      _horarioSeleccionado = null;
      _fechaSeleccionada = null;
    });

    DateTime minFecha = DateTime.now().add(const Duration(days: 3));
    while (minFecha.weekday == 6 || minFecha.weekday == 7) {
      minFecha = minFecha.add(const Duration(days: 1));
    }

    return await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalContext, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 24, right: 24, top: 24,
              bottom: MediaQuery.of(modalContext).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('¿Cuándo quieres tu kit?',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                const SizedBox(height: 8),
                Text('Primera fecha disponible: ${minFecha.day}/${minFecha.month}/${minFecha.year}',
                  style: const TextStyle(color: AppColors.secondaryText, fontSize: 13)),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: modalContext,
                      initialDate: minFecha,
                      firstDate: minFecha,
                      lastDate: DateTime.now().add(const Duration(days: 30)),
                      locale: const Locale('es', 'MX'),
                    );
                    if (picked != null) {
                      setState(() => _fechaSeleccionada = picked);
                      setModalState(() {});
                    }
                  },
                  icon: const Icon(Icons.calendar_today, color: AppColors.primaryDark),
                  label: Text(
                    _fechaSeleccionada == null
                      ? 'Seleccionar fecha'
                      : '${_fechaSeleccionada!.day}/${_fechaSeleccionada!.month}/${_fechaSeleccionada!.year}',
                    style: const TextStyle(color: AppColors.primaryDark),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: AppColors.borderInactive),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Horario de entrega',
                  style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _horarioSeleccionado = '10:00 am – 2:00 pm');
                          setModalState(() {});
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _horarioSeleccionado == '10:00 am – 2:00 pm'
                              ? AppColors.primaryAccent.withOpacity(0.1) : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _horarioSeleccionado == '10:00 am – 2:00 pm'
                                ? AppColors.primaryAccent : AppColors.borderInactive,
                              width: _horarioSeleccionado == '10:00 am – 2:00 pm' ? 2 : 0.5,
                            ),
                          ),
                          child: Text('10:00 am – 2:00 pm',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: _horarioSeleccionado == '10:00 am – 2:00 pm'
                                ? FontWeight.bold : FontWeight.normal,
                              color: _horarioSeleccionado == '10:00 am – 2:00 pm'
                                ? AppColors.primaryAccent : AppColors.secondaryText,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _horarioSeleccionado = '5:00 pm – 8:00 pm');
                          setModalState(() {});
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _horarioSeleccionado == '5:00 pm – 8:00 pm'
                              ? AppColors.primaryAccent.withOpacity(0.1) : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _horarioSeleccionado == '5:00 pm – 8:00 pm'
                                ? AppColors.primaryAccent : AppColors.borderInactive,
                              width: _horarioSeleccionado == '5:00 pm – 8:00 pm' ? 2 : 0.5,
                            ),
                          ),
                          child: Text('5:00 pm – 8:00 pm',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: _horarioSeleccionado == '5:00 pm – 8:00 pm'
                                ? FontWeight.bold : FontWeight.normal,
                              color: _horarioSeleccionado == '5:00 pm – 8:00 pm'
                                ? AppColors.primaryAccent : AppColors.secondaryText,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _fechaSeleccionada != null && _horarioSeleccionado != null
                    ? () {
                        Navigator.pop(ctx, {
                          'fecha': '${_fechaSeleccionada!.day}/${_fechaSeleccionada!.month}/${_fechaSeleccionada!.year}',
                          'horario': _horarioSeleccionado!,
                          'zona': 'Zona Norte, León Gto.',
                        });
                      }
                    : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.cta,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Confirmar entrega',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }
}
