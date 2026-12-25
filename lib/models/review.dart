import 'model_helpers.dart';

/// Firestore collection: `reviews`
/// One review per completed booking - this is what makes AbbotFix
/// reviews trustworthy compared with open Google reviews.
class Review {
  const Review({
    required this.id,
    required this.bookingId,
    required this.userId,
    required this.providerId,
    required this.userName,
    required this.rating,
    this.comment = '',
    this.createdAt,
  });

  final String id;
  final String bookingId;
  final String userId;
  final String providerId;
  final String userName;
  final double rating; // 1..5
  final String comment;
  final DateTime? createdAt;

  Map<String, dynamic> toMap() => {
    'bookingId': bookingId,
    'userId': userId,
    'providerId': providerId,
    'userName': userName,
    'rating': rating,
    'comment': comment,
    'createdAt': createdAt?.toIso8601String(),
  };

  factory Review.fromMap(String id, Map<String, dynamic> map) => Review(
    id: id,
    bookingId: map['bookingId'] as String? ?? '',
    userId: map['userId'] as String? ?? '',
    providerId: map['providerId'] as String? ?? '',
    userName: map['userName'] as String? ?? '',
    rating: parseDouble(map['rating']),
    comment: map['comment'] as String? ?? '',
    createdAt: parseDate(map['createdAt']),
  );
}
