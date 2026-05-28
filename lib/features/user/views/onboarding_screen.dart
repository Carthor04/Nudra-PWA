import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/nudra_button.dart';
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
    this.initialProfile = 'Saludable',
    this.initialPortions = '2',
    this.initialMetas = const [],
    this.initialDias = '4 días',
  });

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _currentStep = 0;

  // Step 0 variables
  late String _selectedProfile;
  late String _selectedPortions;

  // Step 1 variables
  late List<String> _selectedMetas;

  // Step 2 variables
  late String _selectedDias;

  @override
  void initState() {
    super.initState();
    _selectedProfile = widget.initialProfile;
    _selectedPortions = widget.initialPortions;
    _selectedMetas = List.from(widget.initialMetas);
    _selectedDias = widget.initialDias;
  }

  void _nextStep() async {
    if (_currentStep < 2) {
      setState(() {
        _currentStep++;
      });
    } else {
      // Save and navigate
      final user = ref.read(currentUserProvider);
      if (user != null) {
        await UserService().updateUserProfile(user.uid, {
          'perfilActivo': _selectedProfile,
          'porciones': _selectedPortions,
          'metas': _selectedMetas,
          'diasCocina': _selectedDias,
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
              (route) => false);
        }
      }
    }
  }
  
  void _prevStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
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
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.soup_kitchen, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text('nudra', style: Theme.of(context).textTheme.displayLarge?.copyWith(
              color: Colors.white, fontSize: 18)),
          ],
        ),
        leading: _currentStep > 0 
          ? IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: _prevStep,
            )
          : null,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4.0),
          child: LinearProgressIndicator(
            value: (_currentStep + 1) / 3.0,
            backgroundColor: AppColors.borderInactive,
            color: AppColors.primaryAccent,
            minHeight: 4,
          ),
        ),
      ),
      body: Stack(
        children: [
          const BlobDecoration(opacity: 0.15, alignment: Alignment.topRight, size: 220,
            imageUrl: 'https://images.unsplash.com/photo-1490645935967-10de6ba17061?auto=format&fit=crop&w=500&q=60'),
          const BlobDecoration(opacity: 0.12, alignment: Alignment.bottomLeft, size: 160,
            imageUrl: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=500&q=60'),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: _buildCurrentStep(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  NudraButton(
                    text: _currentStep == 2 ? 'Finalizar' : 'Continuar',
                    onPressed: _nextStep,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildStep0();
      case 1:
        return _buildStep1();
      case 2:
        return _buildStep2();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildStep0() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Text('¿Cómo quieres comer?', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.primaryDark)),
        const SizedBox(height: 8),
        const Text('Elige tu perfil. Puedes cambiarlo cuando quieras.', style: TextStyle(color: AppColors.secondaryText)),
        const SizedBox(height: 32),
        
        _buildProfileCard('Saludable', 'Sin procesados, ingredientes frescos', Icons.eco),
        const SizedBox(height: 12),
        _buildProfileCard('Alto en proteína', 'Para mantenerte activo y con energía', Icons.fitness_center),
        const SizedBox(height: 12),
        _buildProfileCard('Cocina regional', 'Recetas mexicanas de verdad', Icons.restaurant),
        
        const SizedBox(height: 32),
        Text('Porciones por receta', style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
        const SizedBox(height: 4),
        const Text('¿Cuántas personas van a comer cada receta?', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _buildPortionChip('2'),
            _buildPortionChip('3'),
            _buildPortionChip('4'),
            _buildPortionChip('5'),
          ],
        ),
      ],
    );
  }

  Widget _buildProfileCard(String title, String subtitle, IconData icon) {
    final isSelected = _selectedProfile == title;
    return GestureDetector(
      onTap: () => setState(() => _selectedProfile = title),
      child: Card(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isSelected ? AppColors.primaryAccent : AppColors.borderInactive,
            width: isSelected ? 2.0 : 0.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primaryAccent.withOpacity(0.1) : AppColors.background,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: isSelected ? AppColors.primaryAccent : AppColors.primaryDark),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.bold, color: AppColors.primaryDark, fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                  ],
                ),
              ),
              if (isSelected) const Icon(Icons.check_circle, color: AppColors.primaryAccent),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPortionChip(String label) {
    final isSelected = _selectedPortions == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val) setState(() => _selectedPortions = label);
      },
      selectedColor: AppColors.primaryAccent,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.primaryDark,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      side: BorderSide(color: isSelected ? AppColors.primaryAccent : AppColors.borderInactive),
      showCheckmark: false,
    );
  }

  Widget _buildStep1() {
    final metas = [
      {'emoji': '💰', 'title': 'Ahorrar dinero', 'sub': 'Gasta menos en comida cada semana'},
      {'emoji': '🥗', 'title': 'Mejorar mi salud', 'sub': 'Come mejor sin esfuerzo extra'},
      {'emoji': '⏱️', 'title': 'Ahorrar tiempo', 'sub': 'Sin ir al super ni pensar qué cocinar'},
      {'emoji': '🌱', 'title': 'Desperdiciar menos', 'sub': 'Ingredientes exactos, sin sobras'},
      {'emoji': '🍳', 'title': 'Probar recetas nuevas', 'sub': 'Descubre platillos que no conocías'},
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Text('¿Cuáles son tus metas?', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.primaryDark)),
        const SizedBox(height: 8),
        const Text('Elige todas las que apliquen.', style: TextStyle(color: AppColors.secondaryText)),
        const SizedBox(height: 24),
        ...metas.map((m) => _buildMetaCard(m['emoji']!, m['title']!, m['sub']!)),
      ],
    );
  }

  Widget _buildMetaCard(String emoji, String title, String subtitle) {
    final isSelected = _selectedMetas.contains(title);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: GestureDetector(
        onTap: () {
          setState(() {
            if (isSelected) {
              _selectedMetas.remove(title);
            } else {
              _selectedMetas.add(title);
            }
          });
        },
        child: Card(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isSelected ? AppColors.primaryAccent : AppColors.borderInactive,
              width: isSelected ? 2.0 : 0.5,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: const TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                    ],
                  ),
                ),
                if (isSelected) const Icon(Icons.check_circle, color: AppColors.primaryAccent) else const Icon(Icons.circle_outlined, color: AppColors.borderInactive),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Text('¿Cuántos días a la semana?', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.primaryDark)),
        const SizedBox(height: 8),
        const Text('Te ayudamos a planear tu menú.', style: TextStyle(color: AppColors.secondaryText)),
        const SizedBox(height: 32),
        _buildDiaCard('3 días', 'Perfecto para empezar', false),
        const SizedBox(height: 16),
        _buildDiaCard('4 días', 'El más popular', true),
        const SizedBox(height: 16),
        _buildDiaCard('5 días', 'Máximo ahorro', false),
      ],
    );
  }

  Widget _buildDiaCard(String title, String subtitle, bool isRecommended) {
    final isSelected = _selectedDias == title;
    return GestureDetector(
      onTap: () => setState(() => _selectedDias = title),
      child: Card(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isSelected ? AppColors.primaryAccent : AppColors.borderInactive,
            width: isSelected ? 2.0 : 0.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 18)),
                        if (isRecommended) ...[
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.cta,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text('⭐ Recomendado', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                        ]
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(subtitle, style: const TextStyle(color: AppColors.secondaryText, fontSize: 14)),
                  ],
                ),
              ),
              if (isSelected) const Icon(Icons.check_circle, color: AppColors.primaryAccent, size: 28) else const Icon(Icons.circle_outlined, color: AppColors.borderInactive, size: 28),
            ],
          ),
        ),
      ),
    );
  }
}
