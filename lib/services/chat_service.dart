import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat_message.dart';
import 'firebase_bootstrap.dart';

/// In-app chat between customer and provider, PER BOOKING.
/// Firestore: chats/{bookingId}/messages/{messageId}
/// Pass the booking id as [chatId] so messages from one job never
/// appear in another job's chat. Chat unlocks after acceptance.
class ChatService {
  ChatService._();
  static final ChatService instance = ChatService._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  Stream<List<ChatMessage>> watchMessages(String chatId) {
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ChatMessage.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String otherUserId,
    required String text,
    String? imageUrl,
  }) async {
    if (!FirebaseBootstrap.isReady) return;
    final chatRef = _db.collection('chats').doc(chatId);
    final message = ChatMessage(
      id: '',
      bookingId: chatId,
      senderId: senderId,
      text: text,
      imageUrl: imageUrl,
      createdAt: DateTime.now(),
    );
    // Keep a small summary on the chat document for chat-list screens.
    await chatRef.set({
      'bookingId': chatId,
      'participants': [senderId, otherUserId],
      'lastMessage': text,
      'lastMessageAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await chatRef.collection('messages').add(message.toMap());
  }
}
