import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/recipe_service.dart';
import 'admin_recipe_form_screen.dart';

class AdminRecetasTab extends StatefulWidget {
  const AdminRecetasTab({super.key});

  @override
  State<AdminRecetasTab> createState() => _AdminRecetasTabState();
}

class _AdminRecetasTabState extends State<AdminRecetasTab> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _recetas = [];
  final RecipeService _recipeService = RecipeService();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final recetas = await _recipeService.getAllRecetasAdmin();
    if (mounted) setState(() { _recetas = recetas; _isLoading = false; });
  }

  Future<void> _toggleActive(Map<String, dynamic> receta) async {
    final nuevoEstado = !(receta['active'] as bool? ?? true);
    await _recipeService.toggleRecetaActive(receta['id'], nuevoEstado);
    _load();
  }

  Future<void> _delete(Map<String, dynamic> receta) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar receta'),
        content: Text('¿Eliminar "${receta['titulo']}"? Esta acción no se puede deshacer.'),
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
      await _recipeService.deleteReceta(receta['id']);
      _load();
    }
  }

  Future<void> _openForm({Map<String, dynamic>? receta}) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AdminRecipeFormScreen(receta: receta)),
    );
    if (result == true) _load();
  }

  Color _dietColor(String? dt) {
    switch (dt) {
      case 'vegetariano':   return AppColors.mint;
      case 'alto-proteina': return Colors.orange;
      case 'balanceado':    return AppColors.primaryAccent;
      default:              return AppColors.borderInactive;
    }
  }

  String _dietLabel(String? dt) {
    switch (dt) {
      case 'vegetariano':   return 'Vegetariano';
      case 'alto-proteina': return 'Proteína';
      case 'balanceado':    return 'Balanceado';
      default:              return 'General';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.primaryAccent,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Nueva receta', style: TextStyle(color: Colors.white)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                itemCount: _recetas.length,
                itemBuilder: (_, i) {
                  final r = _recetas[i];
                  final active = r['active'] as bool? ?? true;
                  final dietType = r['dietType'] as String?;
                  final tiempoTotal = (r['tiempoPrepMin'] as int? ?? 0) +
                      (r['tiempoCoccionMin'] as int? ?? 0);

                  return Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: active ? AppColors.borderInactive : Colors.red.shade200,
                      ),
                    ),
                    child: Opacity(
                      opacity: active ? 1.0 : 0.55,
                      child: Row(
                        children: [
                          // Imagen
                          ClipRRect(
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(12),
                              bottomLeft: Radius.circular(12),
                            ),
                            child: CachedNetworkImage(
                              imageUrl: r['imagenUrl'] ?? '',
                              width: 90,
                              height: 90,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(width: 90, height: 90, color: AppColors.borderInactive),
                              errorWidget: (_, __, ___) => Container(
                                width: 90,
                                height: 90,
                                color: AppColors.borderInactive,
                                child: const Icon(Icons.image_not_supported, color: Colors.white54),
                              ),
                            ),
                          ),
                          // Info
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: _dietColor(dietType).withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          _dietLabel(dietType),
                                          style: TextStyle(fontSize: 10, color: _dietColor(dietType), fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      const Spacer(),
                                      if (!active)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.red.shade50,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text('Inactiva', style: TextStyle(fontSize: 10, color: Colors.red.shade400, fontWeight: FontWeight.bold)),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    r['titulo'] ?? 'Sin nombre',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primaryDark),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$tiempoTotal min  ·  ${r['caloriasXPorcion'] ?? '—'} kcal',
                                    style: const TextStyle(fontSize: 11, color: AppColors.secondaryText),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Acciones
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 20),
                                color: AppColors.primaryAccent,
                                onPressed: () => _openForm(receta: r),
                                tooltip: 'Editar',
                              ),
                              IconButton(
                                icon: Icon(
                                  active ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  size: 20,
                                ),
                                color: active ? Colors.orange : AppColors.mint,
                                onPressed: () => _toggleActive(r),
                                tooltip: active ? 'Desactivar' : 'Activar',
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 20),
                                color: Colors.red,
                                onPressed: () => _delete(r),
                                tooltip: 'Eliminar',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
