import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/recipe_service.dart';

class RecipeDetailScreen extends StatefulWidget {
  final Map<String, dynamic> receta;
  final bool showAddButton;

  const RecipeDetailScreen({super.key, required this.receta, this.showAddButton = true});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  Map<String, dynamic>? _recetaCompleta;
  bool _isLoading = true;
  final TextEditingController _notaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadRecetaCompleta();
  }

  @override
  void dispose() {
    _notaController.dispose();
    super.dispose();
  }

  Future<void> _loadRecetaCompleta() async {
    final id = widget.receta['id'];
    if (id != null) {
      final receta = await RecipeService().getRecetaPorId(id);
      if (mounted) setState(() {
        _recetaCompleta = receta ?? widget.receta;
        _isLoading = false;
      });
    } else {
      if (mounted) setState(() {
        _recetaCompleta = widget.receta;
        _isLoading = false;
      });
    }
  }

  static dynamic _convertFirestore(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.fromEntries(
        value.entries.map((e) => MapEntry(e.key.toString(), _convertFirestore(e.value)))
      );
    } else if (value is List) {
      return value.map(_convertFirestore).toList();
    }
    return value;
  }

  static List<Map<String, dynamic>> _safeCastList(dynamic raw) {
    if (raw == null) return [];
    try {
      final converted = _convertFirestore(raw) as List;
      return converted.map((e) => e as Map<String, dynamic>).toList();
    } catch (e) {
      return [];
    }
  }

  String _getDietLabel(String? dietType) {
    switch (dietType) {
      case 'vegetariano':   return 'Vegetariano';
      case 'alto-proteina': return 'Alto en proteína';
      case 'balanceado':    return 'Balanceado';
      default:              return 'General';
    }
  }

  Color _getDietColor(String? dietType) {
    switch (dietType) {
      case 'vegetariano':   return AppColors.mint;
      case 'alto-proteina': return Colors.orange;
      case 'balanceado':    return AppColors.primaryAccent;
      default:              return AppColors.primaryAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _recetaCompleta == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primaryAccent)),
      );
    }

    final receta = _recetaCompleta!;

    // Ingredientes detallados
    final ingredientesDetalle = _safeCastList(receta['ingredientesDetalle']);

    // Pasos: lista de Strings
    final pasosRaw = receta['pasos'];
    final List<String> pasos = pasosRaw is List
        ? pasosRaw.map((e) => e.toString()).toList()
        : [];

    final int tiempoTotal = (receta['tiempoPrepMin'] as int? ?? 0) +
        (receta['tiempoCoccionMin'] as int? ?? 0);
    final int calorias = receta['caloriasXPorcion'] as int? ?? 0;
    final int porcionesBase = receta['porcionesBase'] as int? ?? 2;
    final String dietType = receta['dietType'] ?? '';
    final perfilColor = _getDietColor(dietType);
    final perfilLabel = _getDietLabel(dietType);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 300,
                pinned: true,
                backgroundColor: AppColors.primaryDark,
                iconTheme: const IconThemeData(color: Colors.white),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(
                        imageUrl: receta['imagenUrl'] ?? '',
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(color: AppColors.borderInactive),
                        errorWidget: (context, url, err) => Container(color: AppColors.borderInactive),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.black.withOpacity(0.4), Colors.transparent],
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(24.0).copyWith(bottom: 180),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Badge de dieta
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: perfilColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          perfilLabel,
                          style: TextStyle(color: perfilColor, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Título
                    Text(
                      receta['titulo'] ?? 'Receta sin nombre',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppColors.primaryDark, fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Píldoras de info
                    Row(
                      children: [
                        _infoPill(Icons.timer, '$tiempoTotal min'),
                        const SizedBox(width: 12),
                        _infoPill(Icons.local_fire_department, '$calorias kcal'),
                        const SizedBox(width: 12),
                        _infoPill(Icons.restaurant, '$porcionesBase porc.'),
                      ],
                    ),
                    const SizedBox(height: 32),
                    // Ingredientes
                    const Text('Ingredientes', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                    const SizedBox(height: 16),
                    ...ingredientesDetalle.map((ing) {
                      final nombre  = ing['nombre']?.toString() ?? '';
                      final cantidad = ing['cantidad'];
                      final unidad  = ing['unidad']?.toString() ?? '';
                      final cantStr = unidad == 'al gusto'
                          ? 'al gusto'
                          : cantidad != null ? '$cantidad $unidad' : unidad;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text(nombre, style: const TextStyle(fontWeight: FontWeight.w500))),
                            Text(cantStr, style: const TextStyle(color: AppColors.primaryAccent, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 32),
                    // Pasos
                    const Text('Pasos', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                    const SizedBox(height: 16),
                    ...pasos.asMap().entries.map((entry) {
                      final numero = entry.key + 1;
                      final descripcion = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 24.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 32, height: 32,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primaryAccent,
                              ),
                              child: Center(child: Text('$numero', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(descripcion, style: const TextStyle(height: 1.5)),
                            ),
                          ],
                        ),
                      );
                    }),
                  ]),
                ),
              ),
            ],
          ),
          if (widget.showAddButton)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.borderInactive, width: 0.5)),
                ),
                child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _notaController,
                    decoration: InputDecoration(
                      hintText: 'Nota para esta receta (opcional)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context, {'id': receta['id'], 'nota': _notaController.text.trim()});
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.cta,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Agregar al kit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          )
        ],
      )
    );
  }

  Widget _infoPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.borderInactive.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.secondaryText),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
