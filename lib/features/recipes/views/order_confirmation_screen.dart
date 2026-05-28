import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/decorative_corner_image.dart';
import '../../../core/widgets/layout_with_nav.dart';
import 'recipe_selection_screen.dart';

class OrderConfirmationScreen extends StatelessWidget {
  final List<String> recetas;
  final int total;
  final String porciones;
  final Map<String, String> entrega;

  const OrderConfirmationScreen({
    super.key,
    required this.recetas,
    required this.total,
    required this.porciones,
    required this.entrega,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        elevation: 0,
        centerTitle: true,
        title: const Text('Mi Pedido', style: TextStyle(color: AppColors.mint, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          const DecorativeCornerImage(
            imageUrl: 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=400',
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                const Center(
                  child: Icon(Icons.check_circle_rounded, size: 80, color: AppColors.primaryAccent),
                ),
                const SizedBox(height: 24),
                Text(
                  '¡Tu Nudra está en camino!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.primaryDark),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Te avisamos cuando salga.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 16),
                ),
                const SizedBox(height: 40),
                
                // Resumen Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('RESUMEN DE TU KIT', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondaryText, fontSize: 12, letterSpacing: 1.2)),
                        const SizedBox(height: 16),
                        ...recetas.map((r) => _buildBulletLine(r)),
                        const SizedBox(height: 16),
                        const Divider(color: AppColors.borderInactive),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Plan', style: TextStyle(color: AppColors.secondaryText)),
                            Text('${recetas.length} Recetas / $porciones Porciones', style: const TextStyle(fontWeight: FontWeight.w500, color: AppColors.primaryDark)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total semanal', style: TextStyle(color: AppColors.secondaryText)),
                            Text('\$$total', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Delivery Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        _buildIconRow(Icons.calendar_today, entrega['fecha'] ?? '', isDarkText: true),
                        const SizedBox(height: 16),
                        _buildIconRow(Icons.access_time, entrega['horario'] ?? '', isDarkText: false),
                        const SizedBox(height: 16),
                        _buildIconRow(Icons.location_on, entrega['zona'] ?? '', isDarkText: false),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 40),
                OutlinedButton(
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LayoutWithNav(initialIndex: 2)),
                      (route) => false,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primaryAccent),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Ver Kit', style: TextStyle(color: AppColors.primaryAccent, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LayoutWithNav()),
                      (route) => false,
                    );
                  },
                  child: const Text('Volver al inicio', style: TextStyle(color: AppColors.secondaryText, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulletLine(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(color: AppColors.primaryDark, fontSize: 16)),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.primaryDark, fontSize: 15))),
        ],
      ),
    );
  }

  Widget _buildIconRow(IconData icon, String text, {required bool isDarkText}) {
    return Row(
      children: [
        Icon(icon, color: AppColors.secondaryText, size: 20),
        const SizedBox(width: 12),
        Text(
          text,
          style: TextStyle(
            color: isDarkText ? AppColors.primaryDark : AppColors.secondaryText,
            fontWeight: isDarkText ? FontWeight.bold : FontWeight.normal,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}
