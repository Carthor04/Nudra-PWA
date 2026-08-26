import 'dart:js' as js;
import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'map_picker_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/nudra_button.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/user_service.dart';
import '../../../core/widgets/blob_decoration.dart';
import '../../auth/views/login_screen.dart';
import 'onboarding_screen.dart';
import '../../../core/widgets/whatsapp_banner.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/pedido_service.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  final bool initialEditMode;
  const ProfileScreen({super.key, this.initialEditMode = false});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final UserService _userService = UserService();
  bool _isLoading = true;
  String _name = 'Cargando...';
  String _email = '';
  String _perfilActivo = '';
  String _diasCocina = '';
  List<String> _metas = [];

  bool _glutenFree = false;
  bool _dairyFree = false;
  bool _shellfishFree = false;
  bool _nutFree = false;
  bool _sugarFree = false;
  String _selectedPortions = '2';
  int _nudraScore = 0;
  bool _hasPrimerKit = false;
  bool _isEditing = false;
  bool _geolocating = false;
  LatLng? _savedLatLng;
  // Estado del permiso de notificaciones: 'default' | 'granted' | 'denied'
  String _notifPermission = 'default';

  final TextEditingController _otraRestriccionController = TextEditingController();
  final TextEditingController _telefonoController = TextEditingController();
  final TextEditingController _calleController = TextEditingController();
  final TextEditingController _numExtController = TextEditingController();
  final TextEditingController _cpController = TextEditingController();
  final TextEditingController _coloniaController = TextEditingController();
  final TextEditingController _ciudadController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _checkNotifPermission();
    if (widget.initialEditMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _isEditing = true);
      });
    }
  }

  @override
  void dispose() {
    _otraRestriccionController.dispose();
    _telefonoController.dispose();
    _calleController.dispose();
    _descripcionController.dispose();
    _numExtController.dispose();
    _cpController.dispose();
    _coloniaController.dispose();
    _ciudadController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final user = ref.read(currentUserProvider);
    if (user != null) {
      final data = await _userService.getUserProfile(user.uid);
      if (data != null) {
        if (mounted) {
          setState(() {
            _name = _capitalize(data['name'] ?? 'Usuario');
            _email = data['email'] ?? '';
            _perfilActivo = data['perfilActivo'] ?? '';
            _diasCocina = data['diasCocina'] ?? '';
            _metas = List<String>.from(data['metas'] ?? []);
            _selectedPortions = data['porciones'] ?? '2';
            final restricciones = data['restricciones'] ?? {};
            _glutenFree = restricciones['gluten'] ?? false;
            _dairyFree = restricciones['lacteos'] ?? false;
            _shellfishFree = restricciones['mariscos'] ?? false;
            _nutFree = restricciones['nueces'] ?? false;
            _sugarFree = restricciones['azucar'] ?? false;
            _otraRestriccionController.text = restricciones['otro'] ?? '';
            
            _telefonoController.text = data['telefono'] ?? '';
            final domicilio = data['domicilio'] ?? {};
            _calleController.text = domicilio['calle'] ?? '';
            _numExtController.text = domicilio['numExt'] ?? '';
            _cpController.text = domicilio['cp'] ?? '';
            _coloniaController.text = domicilio['colonia'] ?? '';
            _ciudadController.text = domicilio['ciudad'] ?? '';
            _descripcionController.text = domicilio['descripcion'] ?? '';
            final lat = domicilio['lat'] as double?;
            final lng = domicilio['lng'] as double?;
            if (lat != null && lng != null) {
              _savedLatLng = LatLng(lat, lng);
            }

            _isLoading = false;
          });
          // Verificar si ya realizó al menos un pedido (async fuera del setState)
          final pedidos = await PedidoService().getTodosPedidos(user.uid);
          final hasPrimerKit = pedidos.any((p) =>
            (p['estado'] as String? ?? '') != 'pendiente_pago' &&
            (p['estado'] as String? ?? '') != 'cancelado');
          if (mounted) {
            _recalculateScoreAndSet(() { _hasPrimerKit = hasPrimerKit; });
          }
        }
      }
    } else {
      setState(() => _isLoading = false);
    }
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  void _recalculateScoreAndSet(Function() updateState) {
    setState(() {
      updateState();

      int score = 0;
      // Datos básicos
      if (_name.trim().isNotEmpty && _name != 'Cargando...') score += 10; // 10%
      if (_telefonoController.text.trim().isNotEmpty) score += 10;         // 10%
      // Perfil culinario
      if (_perfilActivo.isNotEmpty) score += 10;                           // 10%
      if (_diasCocina.isNotEmpty) score += 5;                              // 5%
      if (_metas.isNotEmpty) score += 5;                                   // 5%
      // Domicilio (total 40%)
      if (_calleController.text.trim().isNotEmpty) score += 10;
      if (_numExtController.text.trim().isNotEmpty) score += 7;
      if (_cpController.text.trim().isNotEmpty) score += 8;
      if (_coloniaController.text.trim().isNotEmpty) score += 7;
      if (_ciudadController.text.trim().isNotEmpty) score += 8;
      // Primer kit realizado
      if (_hasPrimerKit) score += 10;                                      // 10%

      _nudraScore = score.clamp(0, 100);
    });
  }

  Future<void> _saveDomicilio() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    await _userService.updateUserProfile(user.uid, {
      'domicilio': {
        'calle': _calleController.text.trim(),
        'numExt': _numExtController.text.trim(),
        'cp': _cpController.text.trim(),
        'colonia': _coloniaController.text.trim(),
        'ciudad': _ciudadController.text.trim(),
        'descripcion': _descripcionController.text.trim(),
        if (_savedLatLng != null) 'lat': _savedLatLng!.latitude,
        if (_savedLatLng != null) 'lng': _savedLatLng!.longitude,
      },
    });
  }

  Future<void> _saveAll() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    // Validar que todos los campos de domicilio estén llenos antes de guardar
    final campos = [
      (_calleController.text.trim(),    'calle'),
      (_numExtController.text.trim(),   'número exterior'),
      (_cpController.text.trim(),       'código postal'),
      (_coloniaController.text.trim(),  'colonia'),
      (_ciudadController.text.trim(),   'ciudad'),
    ];
    // Si el usuario empezó a llenar el domicilio, exigir que esté completo
    final algunoLlenado = campos.any((c) => c.$1.isNotEmpty);
    if (algunoLlenado) {
      final faltantes = campos.where((c) => c.$1.isEmpty).map((c) => c.$2).toList();
      if (faltantes.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Completa el domicilio: falta ${faltantes.join(', ')}.'),
            backgroundColor: Colors.orange.shade700,
          ));
        }
        return;
      }
    }

    await Future.wait([
      _userService.updateUserProfile(user.uid, {
        'telefono': _telefonoController.text.trim(),
        'porciones': _selectedPortions,
        'restricciones': {
          'gluten': _glutenFree,
          'lacteos': _dairyFree,
          'mariscos': _shellfishFree,
          'nueces': _nutFree,
          'azucar': _sugarFree,
          'otro': _otraRestriccionController.text.trim(),
        },
        'nudraScore': _nudraScore,
      }),
      _saveDomicilio(),
    ]);
    _recalculateScoreAndSet(() {});
    if (mounted) {
      setState(() => _isEditing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil guardado exitosamente ✓')));
    }
  }

  void _editProfile() {
    setState(() => _isEditing = true);
  }

  void _cancelEditing() {
    _loadProfile();
    setState(() => _isEditing = false);
  }

  Future<void> _changePassword() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cambiar contraseña',
            style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentCtrl,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Contraseña actual',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Nueva contraseña',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: confirmCtrl,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Confirmar nueva contraseña',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar', style: TextStyle(color: AppColors.secondaryText)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Guardar', style: TextStyle(color: AppColors.primaryAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final currentPwd = currentCtrl.text.trim();
    final newPwd = newCtrl.text.trim();
    final confirmPwd = confirmCtrl.text.trim();

    if (newPwd != confirmPwd) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Las contraseñas nuevas no coinciden')));
      return;
    }
    if (newPwd.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('La contraseña debe tener al menos 6 caracteres')));
      return;
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.email == null) return;
      final credential = EmailAuthProvider.credential(email: user.email!, password: currentPwd);
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPwd);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Contraseña actualizada exitosamente ✓')));
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final msg = switch (e.code) {
        'wrong-password' || 'invalid-credential' => 'Contraseña actual incorrecta',
        'weak-password' => 'La nueva contraseña es muy débil',
        'too-many-requests' => 'Demasiados intentos, intenta más tarde',
        _ => 'Error al cambiar contraseña: ${e.code}',
      };
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  void _goToOnboarding() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OnboardingScreen(
        isEditMode: true,
        initialProfile: _perfilActivo,
        initialPortions: _selectedPortions,
        initialMetas: List.from(_metas),
        initialDias: _diasCocina,
      )),
    ).then((_) => _loadProfile());
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Cerrar sesión',
            style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.bold)),
        content: const Text('¿Seguro que quieres salir de tu cuenta Nudra?',
            style: TextStyle(color: AppColors.secondaryText)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar',
                style: TextStyle(color: AppColors.secondaryText, fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cerrar sesión',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(authServiceProvider).signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      debugPrint('Error al cerrar sesión: $e');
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

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const BlobDecoration(opacity: 0.10, alignment: Alignment.topLeft, size: 200,
            imageUrl: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=500&q=60'),
          const BlobDecoration(opacity: 0.08, alignment: Alignment.bottomRight, size: 160,
            imageUrl: 'https://images.unsplash.com/photo-1490645935967-10de6ba17061?auto=format&fit=crop&w=500&q=60'),
          const BlobDecoration(opacity: 0.07, alignment: Alignment.bottomLeft, size: 100,
            imageUrl: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=500&q=60'),
          SafeArea(
            child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Perfil', style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.bold, fontSize: 28)),
              const SizedBox(height: 16),
              WhatsAppBanner(
                telefono: _telefonoController.text.trim().isEmpty ? null : _telefonoController.text.trim(),
                onAgregar: () => setState(() => _isEditing = true),
              ),
              const SizedBox(height: 8),
              _buildAvatarSection(context),
              const SizedBox(height: 32),
            _buildNudraScore(),
            const SizedBox(height: 32),
            _buildMiPerfilSection(),
            const SizedBox(height: 24),
            _buildDomicilioSection(),
            const SizedBox(height: 24),
            _buildRestrictionsSection(),
            const SizedBox(height: 40),
            _buildNotificacionesSection(),
            _buildInstallSection(),
            if (!_isEditing) ...[
              TextButton(
                onPressed: _logout,
                child: const Text('Cerrar sesión', style: TextStyle(color: AppColors.secondaryText, fontWeight: FontWeight.bold)),
              ),
            ] else ...[
              NudraButton(text: 'Guardar todo', onPressed: _saveAll),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _changePassword,
                icon: const Icon(Icons.lock_outline, size: 18, color: AppColors.primaryDark),
                label: const Text('Cambiar contraseña', style: TextStyle(color: AppColors.primaryDark)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.borderInactive),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _cancelEditing,
                child: const Text('Cancelar', style: TextStyle(color: AppColors.secondaryText, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _logout,
                child: const Text('Cerrar sesión', style: TextStyle(color: AppColors.secondaryText, fontWeight: FontWeight.bold)),
              ),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
      ),
    ],
  ),
    );
  }

  Widget _buildAvatarSection(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: AppColors.primaryDark,
          child: Text(_name.isNotEmpty ? _name[0].toUpperCase() : 'U', style: const TextStyle(color: Colors.white, fontSize: 32)),
        ),
        const SizedBox(height: 16),
        Text(_name, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.primaryDark)),
        const Text('Miembro desde 2026', style: TextStyle(color: AppColors.secondaryText)),
      ],
    );
  }

  Widget _buildNudraScore() {
    final String message = _nudraScore < 30
        ? 'Comienza completando tu información'
        : _nudraScore < 60
            ? 'Buen inicio, sigue completando'
            : _nudraScore < 90
                ? 'Ya casi tienes el 100%'
                : _nudraScore < 100
                    ? 'A un paso del perfil completo'
                    : 'Perfil completo';

    // Milestones: (label, completado, puntos)
    final milestones = [
      ('Agrega tu nombre completo',          _name.isNotEmpty && _name != 'Cargando...', 10),
      ('Registra tu número de WhatsApp',     _telefonoController.text.trim().isNotEmpty, 10),
      ('Elige tu perfil culinario',          _perfilActivo.isNotEmpty,                  10),
      ('Selecciona cuántos días cocinas',    _diasCocina.isNotEmpty,                     5),
      ('Elige tus metas personales',         _metas.isNotEmpty,                          5),
      ('Captura tu calle y número',          _calleController.text.trim().isNotEmpty && _numExtController.text.trim().isNotEmpty, 17),
      ('Agrega CP y colonia',                _cpController.text.trim().isNotEmpty && _coloniaController.text.trim().isNotEmpty,   15),
      ('Confirma tu ciudad',                 _ciudadController.text.trim().isNotEmpty,   8),
      ('Realiza tu primer pedido de kit',    _hasPrimerKit,                             10),
    ];

    final pendientes = milestones.where((m) => !m.$2).toList();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header score
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Nudra Score',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                      const SizedBox(height: 3),
                      Text(message,
                        style: const TextStyle(color: AppColors.mint, fontSize: 12)),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 600),
                  child: Text('$_nudraScore%',
                    key: ValueKey<int>(_nudraScore),
                    style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: _nudraScore / 100,
                backgroundColor: Colors.white24,
                color: AppColors.mint,
                minHeight: 8,
              ),
            ),
          ),
          if (pendientes.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Para llegar al 100%:',
                    style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold,
                      letterSpacing: 0.5)),
                  const SizedBox(height: 10),
                  ...pendientes.map((m) => Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      children: [
                        const Icon(Icons.radio_button_unchecked, size: 14, color: AppColors.mint),
                        const SizedBox(width: 8),
                        Expanded(child: Text(m.$1,
                          style: const TextStyle(color: Colors.white70, fontSize: 12))),
                        Text('+${m.$3}%',
                          style: const TextStyle(color: AppColors.mint, fontSize: 11, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }



  Widget _buildRestrictionsSection() {
    if (!_isEditing) {
      final activeRestrictions = <String>[];
      if (_glutenFree) activeRestrictions.add('Sin Gluten');
      if (_dairyFree) activeRestrictions.add('Sin Lácteos');
      if (_shellfishFree) activeRestrictions.add('Sin Mariscos');
      if (_nutFree) activeRestrictions.add('Sin Nueces');
      if (_sugarFree) activeRestrictions.add('Sin Azúcar');
      final otra = _otraRestriccionController.text.trim();
      if (otra.isNotEmpty) activeRestrictions.add(otra);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: Text('Restricciones Alimentarias',
                style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 16))),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.primaryAccent),
                tooltip: 'Editar restricciones',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: _editProfile,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (activeRestrictions.isEmpty)
            const Text('Sin restricciones configuradas', style: TextStyle(color: AppColors.secondaryText))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: activeRestrictions.map((r) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primaryAccent),
                ),
                child: Text(r, style: const TextStyle(fontSize: 12, color: AppColors.primaryDark, fontWeight: FontWeight.bold)),
              )).toList(),
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Restricciones Alimentarias', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 16)),
        const SizedBox(height: 8),
        SwitchListTile.adaptive(
          title: const Text('Sin Gluten', style: TextStyle(color: AppColors.primaryDark)),
          value: _glutenFree,
          activeColor: AppColors.primaryAccent,
          contentPadding: EdgeInsets.zero,
          onChanged: (val) => _recalculateScoreAndSet(() => _glutenFree = val),
        ),
        SwitchListTile.adaptive(
          title: const Text('Sin Lácteos', style: TextStyle(color: AppColors.primaryDark)),
          value: _dairyFree,
          activeColor: AppColors.primaryAccent,
          contentPadding: EdgeInsets.zero,
          onChanged: (val) => _recalculateScoreAndSet(() => _dairyFree = val),
        ),
        SwitchListTile.adaptive(
          title: const Text('Sin Mariscos', style: TextStyle(color: AppColors.primaryDark)),
          value: _shellfishFree,
          activeColor: AppColors.primaryAccent,
          contentPadding: EdgeInsets.zero,
          onChanged: (val) => _recalculateScoreAndSet(() => _shellfishFree = val),
        ),
        SwitchListTile.adaptive(
          title: const Text('Alergia a Nueces', style: TextStyle(color: AppColors.primaryDark)),
          value: _nutFree,
          activeColor: AppColors.primaryAccent,
          contentPadding: EdgeInsets.zero,
          onChanged: (val) => _recalculateScoreAndSet(() => _nutFree = val),
        ),
        SwitchListTile.adaptive(
          title: const Text('Sin Azúcar', style: TextStyle(color: AppColors.primaryDark)),
          value: _sugarFree,
          activeColor: AppColors.primaryAccent,
          contentPadding: EdgeInsets.zero,
          onChanged: (val) => _recalculateScoreAndSet(() => _sugarFree = val),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _otraRestriccionController,
          decoration: InputDecoration(
            hintText: 'Otra restricción (ej: maní, soya...)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
        ),
      ],
    );
  }

  String _planNombre() {
    const nombres = {'2': 'Dúo', '3': 'Trío', '4': 'Familiar', '5': 'Gran Mesa'};
    const niveles = {'3': 'Esencial', '4': 'Plus', '5': 'Max'};
    final numDias = _diasCocina.replaceAll(RegExp(r'[^0-9]'), '');
    final base  = nombres[_selectedPortions] ?? '';
    final nivel = niveles[numDias] ?? '';
    if (base.isEmpty) return '';
    return nivel.isNotEmpty ? '$base $nivel' : base;
  }

  Widget _buildMiPerfilSection() {
    IconData perfilIcon = Icons.eco;
    if (_perfilActivo == 'Alto en proteína') perfilIcon = Icons.fitness_center;
    if (_perfilActivo == 'Cocina regional') perfilIcon = Icons.restaurant;

    final planNombre = _planNombre();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Título + botón editar
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Mi perfil',
              style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 18)),
            if (!_isEditing)
              TextButton(
                onPressed: _editProfile,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Editar', style: TextStyle(color: AppColors.primaryAccent, fontSize: 13, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // Chip del plan actual
        if (planNombre.isNotEmpty) ...[
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryDark,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.local_dining, color: AppColors.mint, size: 14),
                    const SizedBox(width: 6),
                    Text(planNombre,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _goToOnboarding,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.primaryAccent),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit, color: AppColors.primaryAccent, size: 12),
                      SizedBox(width: 4),
                      Text('Cambiar plan', style: TextStyle(color: AppColors.primaryAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
        ] else ...[
          GestureDetector(
            onTap: _goToOnboarding,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.borderInactive),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.add_circle_outline, color: AppColors.primaryAccent),
                  SizedBox(width: 10),
                  Text('Seleccionar mi plan', style: TextStyle(color: AppColors.primaryAccent, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],

        Row(
          children: [
            Icon(perfilIcon, color: AppColors.primaryAccent),
            const SizedBox(width: 8),
            Text(_perfilActivo.isNotEmpty ? _perfilActivo : 'Sin perfil culinario',
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primaryDark)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(Icons.calendar_today, color: AppColors.primaryAccent),
            const SizedBox(width: 8),
            Text(_diasCocina.isNotEmpty ? _diasCocina : 'Días no seleccionados',
              style: const TextStyle(color: AppColors.secondaryText)),
          ],
        ),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.people_outline, color: AppColors.primaryAccent),
          const SizedBox(width: 8),
          Text('$_selectedPortions porciones por receta',
            style: const TextStyle(color: AppColors.secondaryText)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.phone_outlined, color: AppColors.primaryAccent),
          const SizedBox(width: 8),
          _isEditing
              ? Expanded(
                  child: TextField(
                    controller: _telefonoController,
                    keyboardType: TextInputType.phone,
                    onChanged: (_) => _recalculateScoreAndSet(() {}),
                    decoration: InputDecoration(
                      hintText: 'WhatsApp (ej: 4771234567)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                )
              : Text(
                  _telefonoController.text.isNotEmpty
                      ? _telefonoController.text
                      : 'Sin teléfono registrado',
                  style: const TextStyle(color: AppColors.secondaryText),
                ),
        ]),
        if (_metas.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text('Metas:', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.primaryDark)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _metas.map((m) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.borderInactive.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(m, style: const TextStyle(fontSize: 12, color: AppColors.secondaryText)),
            )).toList(),
          ),
        ],
      ],
    );
  }

  // Usa Firebase Messaging (más confiable que window.Notification.permission
  // en iOS PWA, que puede reportar 'denied' incorrectamente).
  Future<void> _checkNotifPermission() async {
    try {
      final settings = await NotificationService.getPermissionStatus();
      if (mounted) setState(() => _notifPermission = settings);
    } catch (_) {
      // Fallback a la API del navegador si Firebase falla
      try {
        final perm = js.context['Notification']?['permission']?.toString() ?? 'default';
        if (mounted) setState(() => _notifPermission = perm);
      } catch (_) {}
    }
  }

  Future<void> _activarNotificaciones() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final result = await NotificationService().requestAndInit(user.uid);
    if (mounted) {
      setState(() => _notifPermission = result.granted ? 'granted' : 'denied');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(result.granted
            ? '🔔 Notificaciones activadas'
            : result.errorMessage ?? 'Ve a Ajustes → Nudra → Notificaciones → actívalas.'),
        duration: const Duration(seconds: 6),
      ));
    }
  }

  Widget _buildNotificacionesSection() {
    if (_notifPermission == 'granted') return const SizedBox.shrink();

    final denied = _notifPermission == 'denied';
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: denied
            ? Colors.orange.shade50
            : AppColors.primaryAccent.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: denied
              ? Colors.orange.shade300
              : AppColors.primaryAccent.withOpacity(0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: denied ? Colors.orange : AppColors.primaryAccent,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.notifications_outlined,
                color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  denied ? 'Notificaciones bloqueadas' : 'Activa las notificaciones',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  denied
                      ? 'Toca "Reintentar". Si no funciona: Ajustes → Nudra → Notificaciones.'
                      : 'Recibe avisos cuando tu pedido cambie de estado o el equipo te escriba.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                    height: 1.4,
                  ),
                ),
                // Botón siempre visible: "Activar" o "Reintentar"
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: _activarNotificaciones,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: denied ? Colors.orange : AppColors.primaryAccent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      denied ? 'Reintentar' : 'Activar notificaciones',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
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

  Widget _buildInstallSection() {
    return FutureBuilder<bool>(
      future: Future.value(true),
      builder: (context, snapshot) {
        bool isIOS = false;
        bool isInstalledPWA = false;
        bool installAvailable = false;
        try {
          isIOS = js.context.callMethod('isIOS', []) as bool;
          isInstalledPWA = js.context.callMethod('isInstalledPWA', []) as bool;
          installAvailable = js.context['nudraInstallAvailable'] as bool;
        } catch (_) {}

        // Si ya está instalada, no mostrar nada
        if (isInstalledPWA) return const SizedBox.shrink();

        if (isIOS) {
          // Instrucciones para iOS
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.mint.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryAccent.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(children: [
                  Icon(Icons.phone_iphone, color: AppColors.primaryAccent, size: 20),
                  SizedBox(width: 8),
                  Text('Instalar Nudra en iPhone', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                ]),
                const SizedBox(height: 12),
                _buildIOSStep('1', 'Toca el botón compartir', Icons.ios_share),
                _buildIOSStep('2', 'Selecciona "Añadir a pantalla de inicio"', Icons.add_box_outlined),
                _buildIOSStep('3', 'Toca "Añadir" para confirmar', Icons.check_circle_outline),
              ],
            ),
          );
        }

        if (installAvailable) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: ElevatedButton.icon(
              onPressed: () {
                try {
                  js.context.callMethod('installNudra', []);
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No se pudo iniciar la instalación')));
                }
              },
              icon: const Icon(Icons.download, color: Colors.white),
              label: const Text('Instalar Nudra en este dispositivo',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildIOSStep(String number, String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Container(
          width: 24, height: 24,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.primaryAccent),
          child: Center(child: Text(number, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
        ),
        const SizedBox(width: 12),
        Icon(icon, size: 18, color: AppColors.secondaryText),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(color: AppColors.secondaryText, fontSize: 13))),
      ]),
    );
  }

  Future<void> _useGeolocation() async {
    setState(() => _geolocating = true);
    try {
      final position = await html.window.navigator.geolocation.getCurrentPosition(
        enableHighAccuracy: false,
        timeout: const Duration(seconds: 10),
      );
      final lat = position.coords!.latitude;
      final lon = position.coords!.longitude;

      final response = await html.HttpRequest.getString(
        'https://nominatim.openstreetmap.org/reverse?lat=$lat&lon=$lon&format=json&accept-language=es',
      );
      final data = jsonDecode(response) as Map<String, dynamic>;
      final address = (data['address'] as Map<String, dynamic>?) ?? {};

      final colonia = address['suburb'] ?? address['neighbourhood'] ?? address['quarter'] ?? address['village'] ?? '';
      final ciudad = address['city'] ?? address['town'] ?? address['municipality'] ?? '';
      final cp = address['postcode'] ?? '';

      _recalculateScoreAndSet(() {
        if (colonia.toString().isNotEmpty) _coloniaController.text = colonia.toString();
        if (ciudad.toString().isNotEmpty) _ciudadController.text = ciudad.toString();
        if (cp.toString().isNotEmpty) _cpController.text = cp.toString();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ubicación detectada. Verifica los datos y agrega tu calle.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo obtener la ubicación. Verifica los permisos del navegador.')));
      }
    } finally {
      if (mounted) setState(() => _geolocating = false);
    }
  }

  Widget _buildDomicilioSection() {
    if (!_isEditing) {
      final bool hasData = _calleController.text.isNotEmpty ||
                           _numExtController.text.isNotEmpty ||
                           _coloniaController.text.isNotEmpty ||
                           _ciudadController.text.isNotEmpty;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.home_outlined, color: AppColors.primaryAccent),
              const SizedBox(width: 8),
              const Expanded(child: Text('Domicilio de entrega',
                style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 18))),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.primaryAccent),
                tooltip: 'Editar domicilio',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: _editProfile,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!hasData)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderInactive),
              ),
              child: const Column(
                children: [
                  Text('Sin domicilio registrado', style: TextStyle(color: AppColors.secondaryText, fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('Toca Editar perfil para agregar tu dirección 📍', style: TextStyle(color: AppColors.secondaryText, fontSize: 13), textAlign: TextAlign.center),
                ],
              ),
            )
          else ...[
            Row(
              children: [
                const Icon(Icons.signpost, color: AppColors.primaryAccent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    [
                      '${_calleController.text} ${_numExtController.text}'.trim(),
                      if (_cpController.text.trim().isNotEmpty) 'CP ${_cpController.text.trim()}',
                    ].join(', '),
                    style: const TextStyle(color: AppColors.secondaryText),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.location_city, color: AppColors.primaryAccent, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(_coloniaController.text, style: const TextStyle(color: AppColors.secondaryText))),
              ]
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.map, color: AppColors.primaryAccent, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(_ciudadController.text, style: const TextStyle(color: AppColors.secondaryText))),
              ]
            ),
            if (_descripcionController.text.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: AppColors.primaryAccent, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_descripcionController.text, style: const TextStyle(color: AppColors.secondaryText))),
                ]
              ),
            ],
            if (_savedLatLng != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.location_on, color: AppColors.cta, size: 20),
                  const SizedBox(width: 8),
                  const Text('Pin de entrega guardado ✓', style: TextStyle(color: AppColors.cta, fontWeight: FontWeight.w600, fontSize: 13)),
                ]
              ),
            ],
          ]
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Icon(Icons.home_outlined, color: AppColors.primaryAccent),
            SizedBox(width: 8),
            Text('Domicilio de entrega',
              style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 18)),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _geolocating ? null : _useGeolocation,
          icon: _geolocating
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryAccent))
              : const Icon(Icons.my_location, size: 18, color: AppColors.primaryAccent),
          label: Text(
            _geolocating ? 'Detectando ubicación…' : 'Usar mi ubicación actual',
            style: const TextStyle(color: AppColors.primaryDark, fontSize: 13),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: AppColors.primaryAccent),
            padding: const EdgeInsets.symmetric(vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Detecta tu colonia, ciudad y CP. Agrega tu calle y número manualmente.',
          style: TextStyle(color: AppColors.secondaryText, fontSize: 11),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _calleController,
          decoration: InputDecoration(
            labelText: 'Calle',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
          onChanged: (_) => _recalculateScoreAndSet(() {}),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _numExtController,
          decoration: InputDecoration(
            labelText: 'Número exterior',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
          keyboardType: TextInputType.number,
          onChanged: (_) => _recalculateScoreAndSet(() {}),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _cpController,
          decoration: InputDecoration(
            labelText: 'Código postal',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
          keyboardType: TextInputType.number,
          onChanged: (_) => _recalculateScoreAndSet(() {}),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _coloniaController,
          decoration: InputDecoration(
            labelText: 'Colonia',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
          onChanged: (_) => _recalculateScoreAndSet(() {}),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ciudadController,
          decoration: InputDecoration(
            labelText: 'Ciudad',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
          onChanged: (_) => _recalculateScoreAndSet(() {}),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _descripcionController,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: 'Descripción de entrega (opcional)',
            hintText: 'Ej: Casa con fachada blanca y puerta negra',
            hintStyle: const TextStyle(fontSize: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
        const SizedBox(height: 16),
        // Botón para abrir el mapa
        OutlinedButton.icon(
          onPressed: () async {
            final result = await Navigator.push<LatLng>(
              context,
              MaterialPageRoute(
                builder: (_) => MapPickerScreen(initialPosition: _savedLatLng),
              ),
            );
            if (result != null) {
              setState(() => _savedLatLng = result);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Pin guardado. Recuerda tocar "Guardar todo".')),
              );
            }
          },
          icon: Icon(
            _savedLatLng != null ? Icons.location_on : Icons.pin_drop_outlined,
            size: 18,
            color: _savedLatLng != null ? AppColors.cta : AppColors.primaryAccent,
          ),
          label: Text(
            _savedLatLng != null ? 'Pin colocado ✓ — cambiar ubicación' : 'Colocar pin en el mapa',
            style: TextStyle(
              color: _savedLatLng != null ? AppColors.cta : AppColors.primaryDark,
              fontSize: 13,
            ),
          ),
          style: OutlinedButton.styleFrom(
            side: BorderSide(
              color: _savedLatLng != null ? AppColors.cta : AppColors.primaryAccent,
            ),
            padding: const EdgeInsets.symmetric(vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }
}
