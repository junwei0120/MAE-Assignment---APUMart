// ignore_for_file: unnecessary_underscores

import 'package:apumart/services/database/chat_service.dart';
import 'package:apumart/services/date_service.dart';
import 'package:apumart/views/shared/chat_room_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Shared by UMessagePage and SMessagePage.
/// Shows the list of chats, or [emptyWidget] when there are none.
class ChatListView extends StatefulWidget {
  final Widget emptyWidget;

  const ChatListView({super.key, required this.emptyWidget});

  @override
  State<ChatListView> createState() => _ChatListViewState();
}

class _ChatListViewState extends State<ChatListView> {
  final ChatService _chatService = ChatService();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _chatsStream;

  @override
  void initState() {
    super.initState();
    _chatsStream = _chatService.getMyChats();
  }

  @override
  Widget build(BuildContext context) {
    final me = _chatService.currentUserId;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _chatsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final chats = snapshot.data?.docs ?? [];

        if (chats.isEmpty) {
          return widget.emptyWidget;
        }

        return ListView.separated(
          // bottom space so the "New Chat" button doesn't cover the last item
          padding: const EdgeInsets.only(bottom: 160),
          itemCount: chats.length,
          separatorBuilder: (_, __) =>
              const Divider(height: 1, indent: 80, endIndent: 16),
          itemBuilder: (context, index) {
            final data = chats[index].data();
            return _buildChatTile(context, data, me);
          },
        );
      },
    );
  }

  Widget _buildChatTile(
    BuildContext context,
    Map<String, dynamic> data,
    String me,
  ) {
    final theme = Theme.of(context).colorScheme;

    final participants = List<String>.from(data['participants'] ?? []);
    final otherId = participants.firstWhere((id) => id != me, orElse: () => '');

    if (otherId.isEmpty) return const SizedBox.shrink();

    final names = data['participantNames'];
    final images = data['participantImages'];
    final unreadMap = data['unreadCount'];

    final name = (names is Map ? names[otherId]?.toString() : null) ?? 'User';
    final imageUrl = images is Map ? images[otherId]?.toString() : null;

    final unread = (unreadMap is Map && unreadMap[me] is int)
        ? unreadMap[me] as int
        : 0;

    final lastMessage = data['lastMessage']?.toString() ?? '';
    final sentByMe = data['lastSenderId'] == me;

    // null while the server timestamp is still pending
    final time = toDate(data['lastMessageTime']);

    return ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 6,
        ),

        leading: ClipOval(
          child: CachedNetworkImage(
            imageUrl: imageUrl ?? '',
            width: 52,
            height: 52,
            fit: BoxFit.cover,
            maxHeightDiskCache: 100,
            maxWidthDiskCache: 100,

            placeholder: (context, url) => Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              child: const Icon(
                Icons.person,
                size: 28,
              ),
            ),

            errorWidget: (context, url, error) => Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              child: const Icon(
                Icons.person,
                size: 28,
              ),
            ),
          ),
        ),

        title: Text(
          name.isEmpty ? 'User' : name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),

        subtitle: Text(
          sentByMe ? 'You: $lastMessage' : lastMessage,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: unread > 0
                ? FontWeight.w600
                : FontWeight.normal,
          ),
        ),

        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              time == null ? '' : formatChatListTime(time),
              style: TextStyle(
                fontSize: 12,
                color: unread > 0
                    ? theme.primary
                    : theme.outline,
              ),
            ),

            const SizedBox(height: 6),

            if (unread > 0)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 3,
                ),
                constraints: const BoxConstraints(
                  minWidth: 22,
                ),
                decoration: BoxDecoration(
                  color: theme.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  unread > 99 ? '99+' : '$unread',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: theme.onPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            else
              const SizedBox(height: 22),
          ],
        ),

        onTap: () {
          Navigator.push(
            context,
            CupertinoPageRoute(
              builder: (_) => ChatRoomPage(
                otherUserId: otherId,
                otherUserName: name,
              ),
            ),
          );
        },
      );
  }
}