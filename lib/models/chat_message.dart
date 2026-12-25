import 'model_helpers.dart';

/// Firestore: `chats/{chatId}/messages/{messageId}`
/// chatId is built from both user IDs (sorted, joined with "_") so the
/// same two people always land in the same chat - no duplicates.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    this.imageUrl,
    this.isRead = false,
    this.createdAt,
  });

  final String id;
  final String senderId;
  final String text;
  final String? imageUrl;
  final bool isRead;
  final DateTime? createdAt;

  static String chatIdFor(String a, String b) {
    final ids = [a, b]..sort();
    return ids.join('_');
  }

  Map<String, dynamic> toMap() => {
    'senderId': senderId,
    'text': text,
    'imageUrl': imageUrl,
    'isRead': isRead,
    'createdAt': createdAt?.toIso8601String(),
  };

  factory ChatMessage.fromMap(String id, Map<String, dynamic> map) =>
      ChatMessage(
        id: id,
        senderId: map['senderId'] as String? ?? '',
        text: map['text'] as String? ?? '',
        imageUrl: map['imageUrl'] as String?,
        isRead: map['isRead'] as bool? ?? false,
        createdAt: parseDate(map['createdAt']),
      );
}
