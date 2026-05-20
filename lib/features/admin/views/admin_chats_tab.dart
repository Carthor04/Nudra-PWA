import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/chat_service.dart';
import '../../../core/services/user_service.dart';
import '../../chat/views/chat_screen.dart';

class AdminChatsTab extends StatelessWidget {
  const AdminChatsTab({super.key});

  String _formatTime(Timestamp? ts) {
    if (ts == null) return '';
    final dt = ts.toDate().toLocal();
    final now = DateTime.now();
    if (dt.day == now.day && dt.month == now.month && dt.year == now.year) {
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    }
    return '${dt.day}/${dt.month}';
  }

  @override
  Widget build(BuildContext context) {
    final chatService = ChatService();
    final userService = UserService();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: chatService.chatListStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryAccent));
        }

        final chats = snapshot.data?.docs ?? [];

        if (chats.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.chat_bubble_outline,
                    size: 56, color: AppColors.borderInactive),
                const SizedBox(height: 12),
                const Text('Sin conversaciones',
                    style: TextStyle(color: AppColors.secondaryText)),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: chats.length,
          separatorBuilder: (_, __) =>
              const Divider(height: 1, indent: 72),
          itemBuilder: (_, i) {
            final data = chats[i].data();
            final userId = data['userId'] as String? ?? chats[i].id;
            final lastMsg = data['lastMessage'] as String? ?? '';
            final lastAt = data['lastAt'] as Timestamp?;
            final unread = (data['unreadAdmin'] as int?) ?? 0;

            return FutureBuilder<String>(
              future: userService.getUserName(userId),
              builder: (_, snap) {
                final name = snap.data ?? 'Usuario';
                return ListTile(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          userId: userId,
                          isAdmin: true,
                          userName: name,
                        ),
                      ),
                    );
                  },
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primaryDark,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'U',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryDark)),
                  subtitle: Text(
                    lastMsg,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: unread > 0
                          ? AppColors.primaryDark
                          : AppColors.secondaryText,
                      fontWeight:
                          unread > 0 ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(_formatTime(lastAt),
                          style: TextStyle(
                            fontSize: 11,
                            color: unread > 0
                                ? AppColors.primaryAccent
                                : AppColors.secondaryText,
                          )),
                      if (unread > 0) ...[
                        const SizedBox(height: 4),
                        Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            color: AppColors.primaryAccent,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              unread > 9 ? '9+' : '$unread',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
