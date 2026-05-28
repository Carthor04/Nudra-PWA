import 'package:flutter/material.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import '../theme/app_colors.dart';

/// Banner discreto que invita al usuario a agregar su WhatsApp.
/// Se muestra solo cuando el perfil no tiene teléfono registrado.
/// "Omitir" lo oculta permanentemente (localStorage).
/// "Agregar" navega a la pantalla de perfil (tab 3).
///
/// Uso:
/// ```dart
/// WhatsAppBanner(
///   telefono: profile?['telefono'],
///   onAgregar: () { /* navegar a perfil */ },
/// )
/// ```
class WhatsAppBanner extends StatefulWidget {
  final String? telefono;
  final VoidCallback onAgregar;

  const WhatsAppBanner({
    super.key,
    required this.telefono,
    required this.onAgregar,
  });

  @override
  State<WhatsAppBanner> createState() => _WhatsAppBannerState();

  /// Devuelve true si el banner debe mostrarse para este usuario.
  static bool shouldShow(String? telefono) {
    final dismissed = html.window.localStorage['nudra_wa_dismissed'] == '1';
    final hasPhone = (telefono ?? '').trim().isNotEmpty;
    return !dismissed && !hasPhone;
  }
}

class _WhatsAppBannerState extends State<WhatsAppBanner> {
  bool _visible = true;

  void _dismiss() {
    html.window.localStorage['nudra_wa_dismissed'] = '1';
    setState(() => _visible = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible || !WhatsAppBanner.shouldShow(widget.telefono)) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFE7F8F0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF25D366).withOpacity(0.4)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ícono WhatsApp
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: Color(0xFF25D366),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.message, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          // Texto + botones
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Agrega tu WhatsApp',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Recibe actualizaciones de tu pedido directamente en WhatsApp.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        _dismiss(); // ocultar el banner al agregar también
                        widget.onAgregar();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF25D366),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Agregar',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _dismiss,
                      child: const Text(
                        'Omitir',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
