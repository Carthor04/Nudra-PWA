import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/user_service.dart';

class AdminUsuariosTab extends StatefulWidget {
  const AdminUsuariosTab({super.key});

  @override
  State<AdminUsuariosTab> createState() => _AdminUsuariosTabState();
}

class _AdminUsuariosTabState extends State<AdminUsuariosTab> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _usuarios = [];
  String _search = '';
  final UserService _userService = UserService();
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final users = await _userService.getAllUsers();
    if (mounted) setState(() { _usuarios = users; _isLoading = false; });
  }

  List<Map<String, dynamic>> get _filtrados {
    if (_search.isEmpty) return _usuarios;
    final q = _search.toLowerCase();
    return _usuarios.where((u) {
      final name  = (u['name'] ?? '').toString().toLowerCase();
      final email = (u['email'] ?? '').toString().toLowerCase();
      return name.contains(q) || email.contains(q);
    }).toList();
  }

  Future<void> _toggleRole(Map<String, dynamic> user) async {
    final currentRole = user['role'] ?? 'user';
    final newRole = currentRole == 'admin' ? 'user' : 'admin';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(newRole == 'admin' ? 'Dar permisos de admin' : 'Quitar permisos de admin'),
        content: Text(
          newRole == 'admin'
              ? '${user['name'] ?? user['email']} tendrá acceso completo al panel admin.'
              : '${user['name'] ?? user['email']} pasará a ser usuario normal.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              newRole == 'admin' ? 'Dar acceso' : 'Quitar acceso',
              style: TextStyle(color: newRole == 'admin' ? AppColors.primaryAccent : Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _userService.setUserRole(user['uid'], newRole);
      _load();
    }
  }

  Future<void> _deleteUser(Map<String, dynamic> user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar usuario'),
        content: Text('¿Eliminar el perfil de "${user['name'] ?? user['email']}"? Solo se elimina el perfil en Firestore, no la cuenta de autenticación.'),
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
      await _userService.deleteUserProfile(user['uid']);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Buscador
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Buscar por nombre o email...',
              prefixIcon: const Icon(Icons.search, color: AppColors.secondaryText),
              suffixIcon: _search.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () { _searchCtrl.clear(); setState(() => _search = ''); },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primaryAccent, width: 2),
              ),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
        ),

        // Contador
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                '${_filtrados.length} usuario${_filtrados.length != 1 ? 's' : ''}',
                style: const TextStyle(color: AppColors.secondaryText, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Lista
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent))
              : _filtrados.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.person_search, size: 48, color: AppColors.borderInactive),
                          const SizedBox(height: 12),
                          const Text('Sin resultados', style: TextStyle(color: AppColors.secondaryText)),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _filtrados.length,
                        itemBuilder: (_, i) => _UserCard(
                          user: _filtrados[i],
                          onToggleRole: () => _toggleRole(_filtrados[i]),
                          onDelete: () => _deleteUser(_filtrados[i]),
                        ),
                      ),
                    ),
        ),
      ],
    );
  }
}

class _UserCard extends StatelessWidget {
  final Map<String, dynamic> user;
  final VoidCallback onToggleRole;
  final VoidCallback onDelete;

  const _UserCard({required this.user, required this.onToggleRole, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final name  = user['name'] as String? ?? '';
    final email = user['email'] as String? ?? '';
    final role  = user['role'] as String? ?? 'user';
    final isAdmin = role == 'admin';

    final perfilLabel = user['perfilActivo'] as String? ?? '—';
    final porciones = user['porciones'] as String? ?? '—';

    // Iniciales para el avatar
    final initials = name.isNotEmpty
        ? name.trim().split(' ').take(2).map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').join()
        : email.isNotEmpty ? email[0].toUpperCase() : '?';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isAdmin ? AppColors.primaryAccent.withOpacity(0.4) : AppColors.borderInactive),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: 24,
              backgroundColor: isAdmin ? AppColors.primaryAccent : AppColors.borderInactive,
              child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name.isNotEmpty ? name : email,
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isAdmin)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primaryAccent.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('Admin', style: TextStyle(fontSize: 10, color: AppColors.primaryAccent, fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                  if (name.isNotEmpty)
                    Text(email, style: const TextStyle(fontSize: 12, color: AppColors.secondaryText), overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(
                    'Perfil: $perfilLabel  ·  Porciones: $porciones',
                    style: const TextStyle(fontSize: 11, color: AppColors.secondaryText),
                  ),
                ],
              ),
            ),
            // Acciones
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    isAdmin ? Icons.remove_moderator_outlined : Icons.admin_panel_settings_outlined,
                    size: 20,
                    color: isAdmin ? Colors.red : AppColors.primaryAccent,
                  ),
                  onPressed: onToggleRole,
                  tooltip: isAdmin ? 'Quitar admin' : 'Hacer admin',
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                  onPressed: onDelete,
                  tooltip: 'Eliminar perfil',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
