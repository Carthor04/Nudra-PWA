import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/blob_decoration.dart';
import '../../../core/widgets/layout_with_nav.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/user_service.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  final bool isEditMode;
  final String initialProfile;
  final String initialPortions;
  final List<String> initialMetas;
  final String initialDias;

  const OnboardingScreen({
    super.key,
    this.isEditMode = false,
    this.initialProfile = '',
    this.initialPortions = '',
    this.initialMetas = const [],
    this.initialDias = '',
  });

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _currentStep = 0;

  // Paso 0 — Personas
  late String _selectedPortions; // '2','3','4','5'

  // Paso 1 — Días
  late String _selectedDias; // '3 días','4 días','5 días'

  // Paso 2 — Estilo + Metas
  late String _selectedProfile;
  late List<String> _selectedMetas;

  @override
  void initState() {
    super.initState();
    _selectedPortions = widget.initialPortions;
    _selectedDias = widget.initialDias;
    _selectedProfile = widget.initialProfile;
    _selectedMetas = List.from(widget.initialMetas);
  }

  bool get _canContinue {
    switch (_currentStep) {
      case 0: return _selectedPortions.isNotEmpty;
      case 1: return _selectedDias.isNotEmpty;
      default: return _selectedProfile.isNotEmpty;
    }
  }

  void _nextStep() async {
    if (!_canContinue) return;
    if (_currentStep < 2) {
      setState(() => _currentStep++);
    } else {
      final user = ref.read(currentUserProvider);
      if (user != null) {
        await UserService().updateUserProfile(user.uid, {
          'porciones': _selectedPortions,
          'diasCocina': _selectedDias,
          'perfilActivo': _selectedProfile,
          'metas': _selectedMetas,
          'onboardingCompleto': true,
        });
      }
      if (mounted) {
        if (widget.isEditMode) {
          Navigator.pop(context);
        } else {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LayoutWithNav()),
            (route) => false,
          );
        }
      }
    }
  }

  void _prevStep() {
    if (_currentStep > 0) setState(() => _currentStep--);
  }

  // ── Helpers de diseño ────────────────────────────────────────────────────

  Widget _optionCard({
    required String emoji,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
    String? badge,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryAccent.withValues(alpha: 0.06) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primaryAccent : AppColors.borderInactive,
            width: selected ? 2 : 0.8,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: selected ? AppColors.primaryAccent.withValues(alpha: 0.12) : AppColors.background,
                shape: BoxShape.circle,
              ),
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 22))),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(title, style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold,
                        color: selected ? AppColors.primaryAccent : AppColors.primaryDark,
                      )),
                      if (badge != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.cta,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.secondaryText)),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: selected
                  ? const Icon(Icons.check_circle, color: AppColors.primaryAccent, key: ValueKey('on'))
                  : const Icon(Icons.circle_outlined, color: AppColors.borderInactive, key: ValueKey('off')),
            ),
          ],
        ),
      ),
    );
  }

  // ── Paso 0 — ¿Cuántos van a comer? ──────────────────────────────────────

  Widget _buildStep0() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 28),
        const Text('¿Cuántos van\na comer?',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.primaryDark, height: 1.2)),
        const SizedBox(height: 6),
        const Text('Elige para cuántas personas cocinarás cada receta.',
          style: TextStyle(color: AppColors.secondaryText, fontSize: 14)),
        const SizedBox(height: 28),
        _optionCard(
          emoji: '👫', title: 'Dúo — 2 personas', subtitle: 'Pareja o roommates',
          selected: _selectedPortions == '2',
          onTap: () => setState(() => _selectedPortions = '2'),
        ),
        _optionCard(
          emoji: '👨‍👩‍👦', title: 'Trío — 3 personas', subtitle: 'Familia pequeña',
          selected: _selectedPortions == '3',
          onTap: () => setState(() => _selectedPortions = '3'),
        ),
        _optionCard(
          emoji: '👨‍👩‍👧‍👦', title: 'Familiar — 4 personas', subtitle: 'La familia completa',
          selected: _selectedPortions == '4',
          onTap: () => setState(() => _selectedPortions = '4'),
        ),
        _optionCard(
          emoji: '🏡', title: 'Gran Mesa — 5 personas', subtitle: 'Familia grande',
          selected: _selectedPortions == '5',
          onTap: () => setState(() => _selectedPortions = '5'),
        ),
      ],
    );
  }

  // ── Paso 1 — ¿Cuántos días? ──────────────────────────────────────────────

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 28),
        const Text('¿Cuántos días quieres\ncocinar con Nudra?',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.primaryDark, height: 1.2)),
        const SizedBox(height: 6),
        const Text('Así sabremos cuántas recetas incluir en tu kit cada semana.',
          style: TextStyle(color: AppColors.secondaryText, fontSize: 14)),
        const SizedBox(height: 28),
        _optionCard(
          emoji: '🥗', title: '3 días — Esencial', subtitle: 'Lo justo para arrancar',
          selected: _selectedDias == '3 días',
          onTap: () => setState(() => _selectedDias = '3 días'),
        ),
        _optionCard(
          emoji: '🍲', title: '4 días — Plus', subtitle: 'Favorito de nuestros clientes',
          selected: _selectedDias == '4 días',
          badge: 'Popular',
          onTap: () => setState(() => _selectedDias = '4 días'),
        ),
        _optionCard(
          emoji: '🍳', title: '5 días — Max', subtitle: 'Cocina casi toda la semana',
          selected: _selectedDias == '5 días',
          onTap: () => setState(() => _selectedDias = '5 días'),
        ),
        const SizedBox(height: 16),
        // Preview del plan si ya hay porciones + días seleccionados
        if (_selectedPortions.isNotEmpty && _selectedDias.isNotEmpty)
          _buildPlanPreview(),
      ],
    );
  }

  Widget _buildPlanPreview() {
    const nombres = {'2': 'Dúo', '3': 'Trío', '4': 'Familiar', '5': 'Gran Mesa'};
    const niveles = {'3': 'Esencial', '4': 'Plus', '5': 'Max'};
    const precios = {
      '2': {3: 699,  4: 879,  5: 1049},
      '3': {3: 929,  4: 1169, 5: 1399},
      '4': {3: 1149, 4: 1449, 5: 1729},
      '5': {3: 1349, 4: 1699, 5: 2049},
    };
    final numDias = int.tryParse(_selectedDias.replaceAll(RegExp(r'[^0-9]'), '')) ?? 3;
    final planBase = nombres[_selectedPortions] ?? '';
    final planNivel = niveles['$numDias'] ?? '';
    final precio = precios[_selectedPortions]?[numDias] ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text('$planBase $planNivel',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          Text('\$$precio/sem',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.mint)),
          const SizedBox(height: 2),
          Text('$_selectedPortions personas · $numDias recetas · envío incluido',
            style: const TextStyle(fontSize: 12, color: Colors.white60)),
        ],
      ),
    );
  }

  // ── Paso 2 — ¿Cómo quieres cocinar? ─────────────────────────────────────

  Widget _buildStep2() {
    final metas = [
      ('💰', 'Ahorrar dinero',     'Gasta menos en comida cada semana'),
      ('🥗', 'Mejorar mi salud',   'Come mejor sin esfuerzo extra'),
      ('⏱️', 'Ahorrar tiempo',     'Sin ir al super ni pensar qué cocinar'),
      ('🌱', 'Desperdiciar menos', 'Ingredientes exactos, sin sobras'),
      ('🍳', 'Probar recetas nuevas','Descubre platillos que no conocías'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 28),
        const Text('¿Cómo quieres\ncocinar?',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.primaryDark, height: 1.2)),
        const SizedBox(height: 6),
        const Text('Elige tu estilo culinario. Puedes cambiarlo cuando quieras.',
          style: TextStyle(color: AppColors.secondaryText, fontSize: 14)),
        const SizedBox(height: 20),
        _optionCard(
          emoji: '🥦', title: 'Saludable', subtitle: 'Sin procesados, ingredientes frescos',
          selected: _selectedProfile == 'Saludable',
          onTap: () => setState(() => _selectedProfile = 'Saludable'),
        ),
        _optionCard(
          emoji: '💪', title: 'Alto en proteína', subtitle: 'Para mantenerte activo y con energía',
          selected: _selectedProfile == 'Alto en proteína',
          onTap: () => setState(() => _selectedProfile = 'Alto en proteína'),
        ),
        _optionCard(
          emoji: '🌮', title: 'Cocina regional', subtitle: 'Recetas mexicanas de verdad',
          selected: _selectedProfile == 'Cocina regional',
          onTap: () => setState(() => _selectedProfile = 'Cocina regional'),
        ),
        const SizedBox(height: 24),
        const Text('¿Cuáles son tus metas?',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
        const SizedBox(height: 4),
        const Text('Elige todas las que apliquen.',
          style: TextStyle(color: AppColors.secondaryText, fontSize: 13)),
        const SizedBox(height: 12),
        ...metas.map((m) {
          final (emoji, title, subtitle) = m;
          final isSelected = _selectedMetas.contains(title);
          return _optionCard(
            emoji: emoji, title: title, subtitle: subtitle,
            selected: isSelected,
            onTap: () => setState(() {
              isSelected ? _selectedMetas.remove(title) : _selectedMetas.add(title);
            }),
          );
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['¿Cuántos comen?', '¿Cuántos días?', 'Tu estilo'];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        elevation: 0,
        centerTitle: true,
        title: Text(titles[_currentStep],
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        leading: _currentStep > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: _prevStep,
              )
            : widget.isEditMode
                ? IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  )
                : null,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_currentStep + 1) / 3.0,
            backgroundColor: Colors.white24,
            color: AppColors.mint,
            minHeight: 4,
          ),
        ),
      ),
      body: Stack(
        children: [
          const BlobDecoration(opacity: 0.12, alignment: Alignment.topRight, size: 200,
            imageUrl: 'https://images.unsplash.com/photo-1490645935967-10de6ba17061?auto=format&fit=crop&w=500&q=60'),
          const BlobDecoration(opacity: 0.10, alignment: Alignment.bottomLeft, size: 150,
            imageUrl: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=500&q=60'),
          SafeArea(
            child: Column(
              children: [
                // Indicador de paso
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Row(
                    children: List.generate(3, (i) => Expanded(
                      child: Container(
                        height: 4,
                        margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                        decoration: BoxDecoration(
                          color: i <= _currentStep ? AppColors.primaryAccent : AppColors.borderInactive,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    )),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: _currentStep == 0
                        ? _buildStep0()
                        : _currentStep == 1
                            ? _buildStep1()
                            : _buildStep2(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _canContinue ? _nextStep : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.cta,
                        disabledBackgroundColor: AppColors.borderInactive,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      child: Text(
                        _currentStep == 2 ? (widget.isEditMode ? 'Guardar cambios' : 'Listo, empezar') : 'Continuar',
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
