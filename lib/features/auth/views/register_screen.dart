import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/user_service.dart';
import '../../../core/widgets/layout_with_nav.dart';
import 'login_screen.dart';
import '../../user/views/onboarding_screen.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_updateFormState);
    _emailController.addListener(_updateFormState);
    _passwordController.addListener(_updateFormState);
    _confirmPasswordController.addListener(_updateFormState);
  }

  void _updateFormState() => setState(() {});

  bool get _formIsValid =>
    _nameController.text.trim().isNotEmpty &&
    _emailController.text.trim().isNotEmpty &&
    _passwordController.text.length >= 6 &&
    _passwordController.text == _confirmPasswordController.text;

  void _showErrorDialog(String mensaje) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Aviso', style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.bold)),
        content: Text(mensaje),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Entendido', style: TextStyle(color: AppColors.primaryAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  String _traducirError(String error) {
    if (error.contains('invalid-credential') || error.contains('wrong-password') || error.contains('INVALID_LOGIN_CREDENTIALS')) return 'Correo o contraseña incorrectos.';
    if (error.contains('user-not-found')) return 'No encontramos una cuenta con ese correo.';
    if (error.contains('email-already-in-use')) return 'Este correo ya tiene una cuenta registrada. Intenta iniciar sesión.';
    if (error.contains('weak-password')) return 'La contraseña debe tener al menos 6 caracteres.';
    if (error.contains('invalid-email')) return 'El formato del correo no es válido.';
    if (error.contains('too-many-requests')) return 'Demasiados intentos fallidos. Espera unos minutos.';
    if (error.contains('network-request-failed')) return 'Sin conexión a internet. Verifica tu red.';
    return 'Ocurrió un error inesperado. Inténtalo de nuevo.';
  }

  Future<void> _handleRegister() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirm = _confirmPasswordController.text.trim();
    
    if (name.isEmpty || email.isEmpty || password.isEmpty) return;
    
    if (password != confirm) {
      _showErrorDialog('Las contraseñas no coinciden.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ref.read(authServiceProvider).registerWithEmail(email, password, name);
      final user = ref.read(authServiceProvider).currentUser;
      if (user != null) {
        await UserService().createUserProfile(user.uid, name, email);
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const OnboardingScreen()),
            (route) => false,
          );
        }
      }
      // Navigation is triggered by auth state change
    } catch (e) {
      if (mounted) {
        _showErrorDialog(_traducirError(e.toString()));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleLogin() async {
    setState(() => _isLoading = true);
    try {
      final credential = await ref.read(authServiceProvider).signInWithGoogle();
      if (credential?.user != null) {
        final user = credential!.user!;
        await UserService().createUserProfile(
          user.uid,
          user.displayName ?? 'Usuario Google',
          user.email ?? '',
        );
      }
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const OnboardingScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        _showErrorDialog(_traducirError(e.toString()));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.soup_kitchen, size: 56, color: AppColors.primaryDark),
                const SizedBox(height: 8),
                Text(
                  'Crea tu cuenta',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 40),
                
                _buildTextField(
                  controller: _nameController,
                  hint: 'Nombre completo',
                  icon: Icons.person_outline,
                  inputType: TextInputType.name,
                ),
                const SizedBox(height: 16),
                
                _buildTextField(
                  controller: _emailController,
                  hint: 'Correo electrónico',
                  icon: Icons.email_outlined,
                  inputType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                
                _buildPasswordField(
                  controller: _passwordController,
                  hint: 'Contraseña',
                  obscure: _obscurePassword,
                  onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4.0, left: 12.0),
                  child: Text('Mínimo 6 caracteres', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                ),
                const SizedBox(height: 16),

                _buildPasswordField(
                  controller: _confirmPasswordController,
                  hint: 'Confirmar contraseña',
                  obscure: _obscureConfirm,
                  onToggle: () => setState(() => _obscureConfirm = !_obscureConfirm),
                  isLast: true,
                ),
                if (_passwordController.text.isNotEmpty && _confirmPasswordController.text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0, left: 12.0),
                    child: Text(
                      _passwordController.text == _confirmPasswordController.text ? 'Las contraseñas coinciden ✓' : 'Las contraseñas no coinciden',
                      style: TextStyle(
                        color: _passwordController.text == _confirmPasswordController.text ? AppColors.primaryAccent : Colors.red,
                        fontSize: 12
                      ),
                    ),
                  ),
                
                const SizedBox(height: 32),
                
                ElevatedButton(
                  onPressed: _formIsValid && !_isLoading ? _handleRegister : null,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: AppColors.cta,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading 
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Crear cuenta', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 24),
                
                Row(
                  children: [
                    const Expanded(child: Divider(color: AppColors.borderInactive)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text('o continúa con', style: TextStyle(color: AppColors.secondaryText.withOpacity(0.5), fontSize: 12)),
                    ),
                    const Expanded(child: Divider(color: AppColors.borderInactive)),
                  ],
                ),
                const SizedBox(height: 24),
                
                OutlinedButton(
                  onPressed: _isLoading ? null : _handleGoogleLogin,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: AppColors.borderInactive),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    backgroundColor: Colors.white,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: AppColors.primaryDark, shape: BoxShape.circle),
                        child: const Text('G', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      ),
                      const SizedBox(width: 12),
                      const Text('Continuar con Google', style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                
                const SizedBox(height: 48),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('¿Ya tienes cuenta? ', style: TextStyle(color: AppColors.secondaryText)),
                    GestureDetector(
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          PageRouteBuilder(
                            pageBuilder: (context, a1, a2) => const LoginScreen(),
                            transitionDuration: Duration.zero,
                          ),
                        );
                      },
                      child: const Text('Inicia sesión', style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType inputType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.secondaryText),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderInactive),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderInactive),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primaryAccent),
        ),
      ),
      keyboardType: inputType,
      textInputAction: TextInputAction.next,
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
    bool isLast = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.lock_outline, color: AppColors.secondaryText),
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            color: AppColors.secondaryText,
          ),
          onPressed: onToggle,
        ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderInactive),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderInactive),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primaryAccent),
        ),
      ),
      textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
      onSubmitted: isLast ? (_) => _handleRegister() : null,
    );
  }
}
