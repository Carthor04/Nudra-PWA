import 'dart:async';
import 'package:flutter/material.dart';
import '../../features/recipes/views/home_screen.dart';
import '../../features/recipes/views/recipe_selection_screen.dart';
import '../../features/user/views/profile_screen.dart';
import '../../features/recipes/views/my_kit_screen.dart';
import '../../features/admin/views/admin_screen.dart';
import '../../features/chat/views/chat_screen.dart';
import '../theme/app_colors.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/user_service.dart';
import '../services/chat_service.dart';
import '../providers/recipe_selection_provider.dart';

class LayoutWithNav extends StatefulWidget {
  final int initialIndex;
  const LayoutWithNav({super.key, this.initialIndex = 0});

  @override
  State<LayoutWithNav> createState() => _LayoutWithNavState();
}

class _LayoutWithNavState extends State<LayoutWithNav>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late int _currentIndex;
  String _userInitial = 'U';
  bool _isAdmin = false;
  int _unreadChat = 0;
  StreamSubscription? _chatBadgeSub;

  // ── Anti-freeze: AnimationController visual ──────────────────────────────
  // Pulso de opacidad en el icono del AppBar. Opera DENTRO del loop rAF,
  // útil cuando rAF está activo.
  late AnimationController _breathe;

  // ── Anti-freeze: Timer externo ───────────────────────────────────────────
  // En iOS PWA, WebKit puede pausar requestAnimationFrame cuando cree que
  // la app está "idle". Todo lo que vive DENTRO del loop rAF (AnimationController,
  // CSS animations) se detiene junto con él — no puede rescatarse a sí mismo.
  //
  // Timer.periodic → setInterval de JS → iOS NO puede pausarlo.
  // Llamar scheduleFrame() desde setInterval registra un rAF NUEVO desde
  // fuera del loop. iOS DEBE atender ese rAF. Esto rompe el ciclo de congelamiento.
  Timer? _iosKeepalive;

  final List<Widget> _screens = [
    const HomeScreen(),
    const RecipeSelectionScreen(),
    const MyKitScreen(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addObserver(this);
    _loadUserInitial();
    preselectedRecipeNotifier.addListener(_onPreselectedRecipe);

    _breathe = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    // Kick externo cada 500 ms. Si rAF fue pausado por iOS, el siguiente tick
    // del timer lo reactiva sin depender del loop congelado.
    _iosKeepalive = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) WidgetsBinding.instance.scheduleFrame();
    });
  }

  void _onPreselectedRecipe() {
    if (preselectedRecipeNotifier.value != null) {
      setState(() => _currentIndex = 1);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      WidgetsBinding.instance.scheduleFrame();
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _breathe.dispose();
    _iosKeepalive?.cancel();
    _chatBadgeSub?.cancel();
    preselectedRecipeNotifier.removeListener(_onPreselectedRecipe);
    super.dispose();
  }

  Future<void> _loadUserInitial() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final service = UserService();
    final profile = await service.getUserProfile(user.uid);
    final name = profile?['name'] ?? 'U';
    final role = profile?['role'] ?? 'user';

    if (mounted) {
      setState(() {
        _userInitial = name.isNotEmpty ? name[0].toUpperCase() : 'U';
        _isAdmin = role == 'admin';
      });
    }

    // Escuchar el metadata del chat en tiempo real para actualizar el badge
    _chatBadgeSub?.cancel();
    _chatBadgeSub = ChatService()
        .chatMetaStream(user.uid)
        .listen((snapshot) {
      if (!mounted) return;
      final data = snapshot.data();
      final unread = (data?['unreadUser'] as int?) ?? 0;
      if (unread != _unreadChat) {
        setState(() => _unreadChat = unread);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        elevation: 0,
        centerTitle: true,
        title: AnimatedBuilder(
          animation: _breathe,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Opacity(
                // Pulso 0.70 → 1.0: imperceptible para el usuario,
                // suficiente para forzar un paint real cada frame.
                opacity: 0.70 + _breathe.value * 0.30,
                child: const Icon(Icons.soup_kitchen, color: Colors.white, size: 22),
              ),
              Text(
                'nudra',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: Colors.white,
                      fontSize: 20,
                    ),
              ),
            ],
          ),
        ),
        actions: [
          if (_isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings, color: Colors.white),
              tooltip: 'Panel admin',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminScreen()),
              ),
            ),
          // Botón de chat con badge de mensajes no leídos
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white),
                tooltip: 'Chat con Nudra',
                onPressed: () {
                  final user = FirebaseAuth.instance.currentUser;
                  if (user == null) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(
                        userId: user.uid,
                        isAdmin: false,
                        userName: _userInitial,
                      ),
                    ),
                  ).then((_) => _loadUserInitial());
                },
              ),
              if (_unreadChat > 0)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: const BoxDecoration(
                      color: AppColors.cta,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        _unreadChat > 9 ? '9+' : '$_unreadChat',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: GestureDetector(
              onTap: () => setState(() => _currentIndex = 3),
              child: CircleAvatar(
                backgroundColor: AppColors.primaryAccent,
                child: Text(
                  _userInitial,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: _BottomNav(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }
}

// ── Bottom nav estilo Uber Eats ───────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _BottomNav({required this.currentIndex, required this.onTap});

  static const _items = [
    (icon: Icons.home_rounded,           label: 'Inicio'),
    (icon: Icons.restaurant_menu_rounded, label: 'Recetas'),
    (icon: Icons.kitchen_rounded,         label: 'Mi Kit'),
    (icon: Icons.person_rounded,          label: 'Perfil'),
  ];

  @override
  Widget build(BuildContext context) {
    // Leer el safe-area inferior explícitamente (home indicator iPhone).
    // SafeArea en Flutter Web PWA no siempre lo detecta bien, por eso sumamos
    // al menos 12 px extra para garantizar separación del home indicator.
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final bottomPad = bottomInset > 0 ? bottomInset + 4 : 20.0;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.borderInactive, width: 0.5),
        ),
      ),
      padding: EdgeInsets.only(
        top: 8,
        bottom: bottomPad,
        left: 8,
        right: 8,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(_items.length, (i) {
          final item = _items[i];
          final selected = i == currentIndex;
          return GestureDetector(
            onTap: () => onTap(i),
            behavior: HitTestBehavior.opaque,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primaryAccent.withOpacity(0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: Icon(
                    item.icon,
                    size: 24,
                    color: selected ? AppColors.primaryAccent : AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    color: selected ? AppColors.primaryAccent : AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
