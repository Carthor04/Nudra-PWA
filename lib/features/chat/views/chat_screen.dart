import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/chat_service.dart';
import '../../../core/services/user_service.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

class ChatScreen extends StatefulWidget {
  /// [userId] es el ID del usuario dueño del chat.
  /// [isAdmin] indica si quien abre la pantalla es el administrador.
  /// [userName] es el nombre a mostrar en el AppBar (solo para admin).
  final String userId;
  final bool isAdmin;
  final String userName;

  const ChatScreen({
    super.key,
    required this.userId,
    required this.isAdmin,
    required this.userName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _chatService = ChatService();
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _sending = false;
  String _senderName = '';
  String? _userPhone; // teléfono del usuario (solo se carga para admin)

  @override
  void initState() {
    super.initState();
    _senderName = widget.isAdmin ? 'Nudra' : widget.userName;
    _chatService.markRead(widget.userId, byAdmin: widget.isAdmin);
    // Cargar teléfono del cliente para el botón de WhatsApp (solo admin)
    if (widget.isAdmin) _loadUserPhone();
  }

  Future<void> _loadUserPhone() async {
    try {
      final profile = await UserService().getUserProfile(widget.userId);
      if (mounted) setState(() => _userPhone = profile?['telefono'] as String?);
    } catch (_) {}
  }

  void _openWhatsApp() {
    final phone = (_userPhone ?? '').replaceAll(RegExp(r'\D'), '');
    if (phone.isEmpty) return;
    final nombre = widget.userName.split(' ').first;
    final texto = '¡Hola $nombre! 👋 Te escribimos del equipo de Nudra. ¿En qué podemos ayudarte?';
    final numCompleto = phone.startsWith('52') ? phone : '52$phone';
    html.window.open(
      'https://wa.me/$numCompleto?text=${Uri.encodeComponent(texto)}',
      '_blank',
    );
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _inputCtrl.clear();
    await _chatService.sendMessage(
      userId: widget.userId,
      text: text,
      isAdmin: widget.isAdmin,
      senderName: _senderName,
    );
    setState(() => _sending = false);
    // Scroll al final después de enviar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        iconTheme: const IconThemeData(color: Colors.white),
        title: widget.isAdmin
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.userName,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                  const Text('Chat con cliente',
                      style: TextStyle(color: Colors.white60, fontSize: 11)),
                ],
              )
            : const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Chat con Nudra',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                  Text('Estamos aquí para ayudarte',
                      style: TextStyle(color: Colors.white60, fontSize: 11)),
                ],
              ),
        // Botón WhatsApp solo visible para el admin y cuando hay teléfono
        actions: widget.isAdmin && (_userPhone ?? '').isNotEmpty
            ? [
                IconButton(
                  tooltip: 'Contactar por WhatsApp',
                  icon: const Icon(Icons.message, color: Color(0xFF25D366)),
                  onPressed: _openWhatsApp,
                ),
              ]
            : null,
      ),
      body: Column(
        children: [
          // ── Lista de mensajes ────────────────────────────────────────────
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _chatService.messagesStream(widget.userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.primaryAccent));
                }

                final docs = snapshot.data?.docs ?? [];

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chat_bubble_outline,
                            size: 56,
                            color: AppColors.borderInactive),
                        const SizedBox(height: 12),
                        const Text('Inicia la conversación',
                            style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 15)),
                        const SizedBox(height: 6),
                        const Text('¿Tienes alguna duda sobre tu kit?',
                            style: TextStyle(
                                color: AppColors.secondaryText, fontSize: 12)),
                      ],
                    ),
                  );
                }

                // Scroll al final cuando llegan mensajes nuevos
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scrollCtrl.hasClients) {
                    _scrollCtrl.jumpTo(
                        _scrollCtrl.position.maxScrollExtent);
                  }
                });

                return ListView.builder(
                  controller: _scrollCtrl,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final data = docs[i].data();
                    final isAdminMsg = data['isAdmin'] as bool? ?? false;
                    // Desde la perspectiva del cliente: admin = ellos, !admin = yo
                    // Desde la perspectiva del admin: admin = yo, !admin = cliente
                    final isMine = widget.isAdmin ? isAdminMsg : !isAdminMsg;
                    return _MessageBubble(
                      text: data['text'] ?? '',
                      isMine: isMine,
                      senderName: data['senderName'] ?? '',
                      timestamp: data['timestamp'] as Timestamp?,
                    );
                  },
                );
              },
            ),
          ),

          // ── Input ────────────────────────────────────────────────────────
          _buildInput(),
        ],
      ),
    );
  }

  Widget _buildInput() {
    // No ajustamos viewInsets.bottom manualmente — el Scaffold con
    // resizeToAvoidBottomInset:true ya empuja el Column cuando aparece
    // el teclado. Hacerlo manualmente causa doble ajuste en iOS PWA.
    final bottomSafeArea = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 8,
        top: 8,
        bottom: bottomSafeArea > 0 ? bottomSafeArea : 12,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.borderInactive, width: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _inputCtrl,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Escribe un mensaje…',
                hintStyle: const TextStyle(color: AppColors.secondaryText),
                filled: true,
                fillColor: AppColors.background,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (_) => _send(),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _send,
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: AppColors.primaryAccent,
                shape: BoxShape.circle,
              ),
              child: _sending
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.send_rounded,
                      color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Burbuja de mensaje ────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final String text;
  final bool isMine;
  final String senderName;
  final Timestamp? timestamp;

  const _MessageBubble({
    required this.text,
    required this.isMine,
    required this.senderName,
    required this.timestamp,
  });

  String _formatTime(Timestamp? ts) {
    if (ts == null) return '';
    final dt = ts.toDate().toLocal();
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMine ? AppColors.primaryAccent : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment:
              isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isMine)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  senderName,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryAccent,
                  ),
                ),
              ),
            Text(
              text,
              style: TextStyle(
                color: isMine ? Colors.white : AppColors.primaryDark,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formatTime(timestamp),
              style: TextStyle(
                fontSize: 10,
                color: isMine
                    ? Colors.white.withOpacity(0.7)
                    : AppColors.secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
