import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../domain/entities/conversation.dart';

class ConversationTile extends StatelessWidget {
  final Conversation conversation;
  final String currentUsername;
  final VoidCallback onTap;

  const ConversationTile({
    Key? key,
    required this.conversation,
    required this.currentUsername,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final lastMessage = conversation.messages.isNotEmpty
        ? conversation.messages.last
        : null;

    final recipientName = conversation.recipient.isNotEmpty
        ? conversation.recipient
        : 'Unknown';
    final avatarLetter = recipientName.isNotEmpty
        ? recipientName[0].toUpperCase()
        : '?';

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).primaryColor,
        child: Text(
          avatarLetter,
          style: const TextStyle(color: Colors.white),
        ),
      ),
      title: Text(
        recipientName,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      subtitle: lastMessage != null
          ? Text(
              lastMessage.sender == currentUsername
                  ? 'You: ${lastMessage.content}'
                  : lastMessage.content,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.grey.shade600,
              ),
            )
          : null,
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            _formatTime(conversation.lastMessageTime),
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
          if (lastMessage != null && lastMessage.sender == currentUsername)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Icon(
                lastMessage.isSent ? Icons.done_all : Icons.done,
                size: 16,
                color: lastMessage.isSent ? Colors.blue : Colors.grey,
              ),
            ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inDays > 6) {
      return DateFormat('MMM d').format(time);
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}