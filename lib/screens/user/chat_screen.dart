import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';

/// In-app chat between customer and provider, PER BOOKING.
/// Real flow: ChatService streams chats/{bookingId}/messages.
/// Demo flow: AppState keeps a separate message list per booking,
/// with an auto-reply from the other side of this booking.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.title, required this.bookingId});

  final String title;
  final String bookingId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final state = context.read<AppState>();
    state.sendChatMessage(widget.bookingId, text);
    _controller.clear();
    // Demo auto-reply so the screen feels alive in viva.
    if (state.isDemoMode) {
      Future<void>.delayed(const Duration(seconds: 2), () {
        if (mounted) state.receiveDemoReply(widget.bookingId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final messages = state
        .messagesForBooking(widget.bookingId)
        .where((m) => m.text.isNotEmpty)
        .toList();
    final timeFormat = DateFormat('h:mm a');

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: messages.isEmpty
                ? const Center(
                    child: Text('No messages yet for this booking.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      final mine = message.senderId == state.userId;
                      return Align(
                        alignment:
                            mine ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75,
                          ),
                          decoration: BoxDecoration(
                            color:
                                mine ? const Color(0xFF0E7C5B) : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: mine
                                ? null
                                : Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                message.text,
                                style: TextStyle(
                                  color: mine ? Colors.white : Colors.black87,
                                ),
                              ),
                              if (message.createdAt != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  timeFormat.format(message.createdAt!),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color:
                                        mine ? Colors.white70 : Colors.black45,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.photo_camera),
                    tooltip: 'Send photo',
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Photo chat connects with Firebase Storage.',
                          ),
                        ),
                      );
                    },
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF0E7C5B),
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _send,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
