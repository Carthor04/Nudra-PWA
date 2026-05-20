import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/nudra_button.dart';
import '../../user/views/onboarding_screen.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // 60% Superior primaryDark
          Expanded(
            flex: 6,
            child: Container(
              color: AppColors.primaryDark,
              width: double.infinity,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.soup_kitchen, size: 80, color: Colors.white),
                  const SizedBox(height: 16),
                  Text(
                    'nudra',
                    style: GoogleFonts.dmSerifDisplay(
                      color: Colors.white,
                      fontSize: 48,
                      letterSpacing: 2.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ingredientes frescos. Recetas reales.',
                    style: GoogleFonts.quicksand(
                      color: AppColors.mint.withOpacity(0.6),
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  )
                ],
              ),
            ),
          ),
          // 40% Inferior background
          Expanded(
            flex: 4,
            child: Container(
              color: AppColors.background,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Bienvenido a tu cocina semanal',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.quicksand(
                      color: AppColors.secondaryText,
                      fontSize: 16,
                    ),
                  ),
                  const Spacer(),
                  NudraButton(
                    text: 'Comenzar',
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const OnboardingScreen()));
                    },
                  ),
                  const SizedBox(height: 16),
                  NudraButton(
                    text: 'Ya tengo cuenta',
                    isOutlined: true,
                    onPressed: () {
                      // Acción dummy de login
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
