import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/recipe_service.dart';

class AdminRecipeFormScreen extends StatefulWidget {
  /// Si [receta] es null, se crea una receta nueva.
  /// Si [receta] tiene datos, se edita la receta existente.
  final Map<String, dynamic>? receta;

  const AdminRecipeFormScreen({super.key, this.receta});

  @override
  State<AdminRecipeFormScreen> createState() => _AdminRecipeFormScreenState();
}

class _AdminRecipeFormScreenState extends State<AdminRecipeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;
  bool get _isEditing => widget.receta != null;

  // Campos básicos
  late final TextEditingController _tituloCtrl;
  late final TextEditingController _imagenUrlCtrl;
  late final TextEditingController _prepMinCtrl;
  late final TextEditingController _coccionMinCtrl;
  late final TextEditingController _caloriasCtrl;
  late final TextEditingController _porcionesCtrl;

  String _dietType = 'balanceado';
  String _dificultad = 'media';
  bool _active = true;

  // Alergenos
  final _alergenosOpciones = ['lacteos', 'gluten', 'mariscos', 'nueces', 'huevo', 'soya', 'maiz'];
  List<String> _alergenos = [];

  // Ingredientes detalle
  final List<_IngRow> _ingredientes = [];

  // Pasos
  final List<TextEditingController> _pasosCtrl = [];

  static const _unidades = [
    'g', 'kg', 'ml', 'l', 'taza', 'cucharada', 'cucharadita',
    'pieza', 'diente', 'rebanada', 'rama', 'hoja', 'pizca', 'sobre', 'al gusto',
  ];

  @override
  void initState() {
    super.initState();
    final r = widget.receta;
    _tituloCtrl    = TextEditingController(text: r?['titulo'] ?? '');
    _imagenUrlCtrl = TextEditingController(text: r?['imagenUrl'] ?? '');
    _prepMinCtrl   = TextEditingController(text: r?['tiempoPrepMin']?.toString() ?? '');
    _coccionMinCtrl= TextEditingController(text: r?['tiempoCoccionMin']?.toString() ?? '');
    _caloriasCtrl  = TextEditingController(text: r?['caloriasXPorcion']?.toString() ?? '');
    _porcionesCtrl = TextEditingController(text: r?['porcionesBase']?.toString() ?? '2');

    if (r != null) {
      _dietType  = r['dietType'] ?? 'balanceado';
      _dificultad= r['dificultad'] ?? 'media';
      _active    = r['active'] as bool? ?? true;
      _alergenos = List<String>.from(r['alergenos'] ?? []);

      // Ingredientes
      final rawIng = r['ingredientesDetalle'];
      if (rawIng is List) {
        for (final item in rawIng) {
          if (item is Map) {
            final unidad = item['unidad']?.toString() ?? 'g';
            _ingredientes.add(_IngRow(
              nombre:   TextEditingController(text: item['nombre']?.toString() ?? ''),
              cantidad: TextEditingController(text: item['cantidad']?.toString() ?? ''),
              unidad:   _unidades.contains(unidad) ? unidad : 'g',
            ));
          }
        }
      }

      // Pasos
      final rawPasos = r['pasos'];
      if (rawPasos is List) {
        for (final p in rawPasos) {
          _pasosCtrl.add(TextEditingController(text: p.toString()));
        }
      }
    }

    // Mínimo un ingrediente y un paso vacíos si es nueva receta
    if (_ingredientes.isEmpty) _addIngrediente();
    if (_pasosCtrl.isEmpty) _addPaso();
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _imagenUrlCtrl.dispose();
    _prepMinCtrl.dispose();
    _coccionMinCtrl.dispose();
    _caloriasCtrl.dispose();
    _porcionesCtrl.dispose();
    for (final row in _ingredientes) row.dispose();
    for (final c in _pasosCtrl) c.dispose();
    super.dispose();
  }

  void _addIngrediente() {
    setState(() => _ingredientes.add(_IngRow(
      nombre:   TextEditingController(),
      cantidad: TextEditingController(),
      unidad:   'g',
    )));
  }

  void _removeIngrediente(int i) {
    setState(() {
      _ingredientes[i].dispose();
      _ingredientes.removeAt(i);
    });
  }

  void _addPaso() {
    setState(() => _pasosCtrl.add(TextEditingController()));
  }

  void _removePaso(int i) {
    setState(() {
      _pasosCtrl[i].dispose();
      _pasosCtrl.removeAt(i);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    // Validar al menos un ingrediente con nombre
    if (_ingredientes.every((r) => r.nombre.text.trim().isEmpty)) {
      _showSnack('Agrega al menos un ingrediente.');
      return;
    }
    // Validar al menos un paso
    if (_pasosCtrl.every((c) => c.text.trim().isEmpty)) {
      _showSnack('Agrega al menos un paso.');
      return;
    }

    setState(() => _isSaving = true);

    final ingredientesDetalle = _ingredientes
        .where((r) => r.nombre.text.trim().isNotEmpty)
        .map((r) {
          final cantStr = r.cantidad.text.trim();
          final cantNum = num.tryParse(cantStr);
          return {
            'nombre': r.nombre.text.trim(),
            'cantidad': r.unidad == 'al gusto' ? null : (cantNum ?? cantStr),
            'unidad': r.unidad,
          };
        })
        .toList();

    final pasos = _pasosCtrl
        .map((c) => c.text.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    // ingredientes (lista plana de nombres) para el recommender
    final ingredientes = ingredientesDetalle
        .map((i) => (i['nombre'] as String).toLowerCase())
        .toList();

    final data = {
      'titulo':            _tituloCtrl.text.trim(),
      'imagenUrl':         _imagenUrlCtrl.text.trim(),
      'tiempoPrepMin':     int.tryParse(_prepMinCtrl.text.trim()) ?? 0,
      'tiempoCoccionMin':  int.tryParse(_coccionMinCtrl.text.trim()) ?? 0,
      'caloriasXPorcion':  int.tryParse(_caloriasCtrl.text.trim()) ?? 0,
      'porcionesBase':     int.tryParse(_porcionesCtrl.text.trim()) ?? 2,
      'dietType':          _dietType,
      'dificultad':        _dificultad,
      'active':            _active,
      'alergenos':         _alergenos,
      'ingredientes':      ingredientes,
      'ingredientesDetalle': ingredientesDetalle,
      'pasos':             pasos,
      'nutritionTags':     [_dietType],
    };

    try {
      final service = RecipeService();
      if (_isEditing) {
        await service.updateReceta(widget.receta!['id'], data);
      } else {
        await service.createReceta(data);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        _showSnack('Error al guardar: $e');
      }
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Editar receta' : 'Nueva receta',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primaryDark,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
            )
          else
            TextButton(
              onPressed: _save,
              child: const Text('Guardar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            // ── Información básica ─────────────────────────────────────────────
            _sectionTitle('Información básica'),
            const SizedBox(height: 12),
            _field('Título de la receta', _tituloCtrl, required: true),
            const SizedBox(height: 12),
            _field('URL de imagen (Cloudinary)', _imagenUrlCtrl, required: true, hint: 'https://res.cloudinary.com/...'),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _numField('Prep. (min)', _prepMinCtrl)),
                const SizedBox(width: 12),
                Expanded(child: _numField('Cocción (min)', _coccionMinCtrl)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _numField('Calorías/porción', _caloriasCtrl)),
                const SizedBox(width: 12),
                Expanded(child: _numField('Porciones base', _porcionesCtrl)),
              ],
            ),
            const SizedBox(height: 16),

            // Tipo de dieta y dificultad
            Row(
              children: [
                Expanded(
                  child: _dropdownField(
                    label: 'Tipo de dieta',
                    value: _dietType,
                    items: const {
                      'vegetariano':   'Vegetariano',
                      'alto-proteina': 'Alto proteína',
                      'balanceado':    'Balanceado',
                    },
                    onChanged: (v) => setState(() => _dietType = v!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _dropdownField(
                    label: 'Dificultad',
                    value: _dificultad,
                    items: const {
                      'facil':  'Fácil',
                      'media':  'Media',
                      'dificil':'Difícil',
                    },
                    onChanged: (v) => setState(() => _dificultad = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Activa
            SwitchListTile(
              value: _active,
              onChanged: (v) => setState(() => _active = v),
              title: const Text('Receta activa', style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w600)),
              subtitle: Text(_active ? 'Visible para usuarios' : 'Oculta para usuarios', style: const TextStyle(fontSize: 12)),
              activeColor: AppColors.primaryAccent,
              contentPadding: EdgeInsets.zero,
            ),

            const Divider(height: 32),

            // ── Alérgenos ──────────────────────────────────────────────────────
            _sectionTitle('Alérgenos'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: _alergenosOpciones.map((a) {
                final selected = _alergenos.contains(a);
                return FilterChip(
                  label: Text(a, style: TextStyle(fontSize: 12, color: selected ? Colors.white : AppColors.primaryDark)),
                  selected: selected,
                  selectedColor: Colors.red.shade400,
                  checkmarkColor: Colors.white,
                  onSelected: (v) => setState(() {
                    if (v) _alergenos.add(a); else _alergenos.remove(a);
                  }),
                );
              }).toList(),
            ),

            const Divider(height: 32),

            // ── Ingredientes ───────────────────────────────────────────────────
            Row(
              children: [
                _sectionTitle('Ingredientes'),
                const Spacer(),
                TextButton.icon(
                  onPressed: _addIngrediente,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Agregar'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.primaryAccent),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._ingredientes.asMap().entries.map((entry) {
              final i = entry.key;
              final row = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Número
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text('${i + 1}.', style: const TextStyle(color: AppColors.secondaryText, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 8),
                    // Nombre
                    Expanded(
                      flex: 4,
                      child: TextFormField(
                        controller: row.nombre,
                        decoration: _inputDeco('Ingrediente'),
                        textCapitalization: TextCapitalization.sentences,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Cantidad
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: row.cantidad,
                        decoration: _inputDeco('Cant.'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        enabled: row.unidad != 'al gusto',
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Unidad
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        value: row.unidad,
                        decoration: _inputDeco('Unidad'),
                        isExpanded: true,
                        items: _unidades.map((u) => DropdownMenuItem(value: u, child: Text(u, style: const TextStyle(fontSize: 13)))).toList(),
                        onChanged: (v) {
                          if (v != null) setState(() {
                            row.unidad = v;
                            if (v == 'al gusto') row.cantidad.clear();
                          });
                        },
                      ),
                    ),
                    // Eliminar
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 20),
                      onPressed: _ingredientes.length > 1 ? () => _removeIngrediente(i) : null,
                    ),
                  ],
                ),
              );
            }),

            const Divider(height: 32),

            // ── Pasos ──────────────────────────────────────────────────────────
            Row(
              children: [
                _sectionTitle('Pasos'),
                const Spacer(),
                TextButton.icon(
                  onPressed: _addPaso,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Agregar'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.primaryAccent),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._pasosCtrl.asMap().entries.map((entry) {
              final i = entry.key;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Círculo numerado
                    Container(
                      width: 28, height: 28,
                      margin: const EdgeInsets.only(top: 10, right: 10),
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.primaryAccent),
                      child: Center(child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _pasosCtrl[i],
                        decoration: _inputDeco('Descripción del paso...'),
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 20),
                      onPressed: _pasosCtrl.length > 1 ? () => _removePaso(i) : null,
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 40),

            // Botón guardar
            ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.cta,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                _isEditing ? 'Guardar cambios' : 'Crear receta',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ─── Helpers UI ─────────────────────────────────────────────────────────────

  Widget _sectionTitle(String title) {
    return Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryDark));
  }

  InputDecoration _inputDeco(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primaryAccent, width: 2),
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, {bool required = false, String? hint}) {
    return TextFormField(
      controller: ctrl,
      decoration: _inputDeco(label, hint: hint),
      textCapitalization: TextCapitalization.sentences,
      validator: required ? (v) => (v == null || v.trim().isEmpty) ? 'Campo requerido' : null : null,
    );
  }

  Widget _numField(String label, TextEditingController ctrl) {
    return TextFormField(
      controller: ctrl,
      decoration: _inputDeco(label),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    );
  }

  Widget _dropdownField({
    required String label,
    required String value,
    required Map<String, String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: _inputDeco(label),
      items: items.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, style: const TextStyle(fontSize: 13)))).toList(),
      onChanged: onChanged,
    );
  }
}

/// Fila mutable de ingrediente (nombre + cantidad + unidad).
class _IngRow {
  final TextEditingController nombre;
  final TextEditingController cantidad;
  String unidad;

  _IngRow({required this.nombre, required this.cantidad, required this.unidad});

  void dispose() {
    nombre.dispose();
    cantidad.dispose();
  }
}
