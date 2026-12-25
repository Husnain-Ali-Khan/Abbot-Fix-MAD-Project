import 'model_helpers.dart';

/// Firestore: `chats/{bookingId}/messages/{messageId}`
/// Chat is PER BOOKING: messages for one job never appear in another
/// job's chat, even between the same customer and provider.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    this.bookingId = '',
    this.imageUrl,
    this.isRead = false,
    this.createdAt,
  });

  final String id;
  final String senderId;
  final String text;

  /// The booking this message belongs to.
  final String bookingId;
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
        'bookingId': bookingId,
        'imageUrl': imageUrl,
        'isRead': isRead,
        'createdAt': createdAt?.toIso8601String(),
      };

  factory ChatMessage.fromMap(String id, Map<String, dynamic> map) =>
      ChatMessage(
        id: id,
        senderId: map['senderId'] as String? ?? '',
        text: map['text'] as String? ?? '',
        bookingId: map['bookingId'] as String? ?? '',
        imageUrl: map['imageUrl'] as String?,
        isRead: map['isRead'] as bool? ?? false,
        createdAt: parseDate(map['createdAt']),
      );
}
