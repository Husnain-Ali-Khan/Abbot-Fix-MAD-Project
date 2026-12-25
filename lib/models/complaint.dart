import 'model_helpers.dart';

enum ComplaintStatus { open, resolved }

/// Firestore collection: `complaints`
/// Admin reads these and can warn/block the provider.
class Complaint {
  const Complaint({
    required this.id,
    required this.userId,
    required this.providerId,
    required this.bookingId,
    required this.userName,
    required this.providerName,
    required this.reason,
    this.description = '',
    this.status = ComplaintStatus.open,
    this.adminReply = '',
    this.createdAt,
  });

  final String id;
  final String userId;
  final String providerId;
  final String bookingId;
  final String userName;
  final String providerName;
  final String reason;
  final String description;
  final ComplaintStatus status;
  final String adminReply;
  final DateTime? createdAt;

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'providerId': providerId,
    'bookingId': bookingId,
    'userName': userName,
    'providerName': providerName,
    'reason': reason,
    'description': description,
    'status': status.name,
    'adminReply': adminReply,
    'createdAt': createdAt?.toIso8601String(),
  };

  factory Complaint.fromMap(String id, Map<String, dynamic> map) => Complaint(
    id: id,
    userId: map['userId'] as String? ?? '',
    providerId: map['providerId'] as String? ?? '',
    bookingId: map['bookingId'] as String? ?? '',
    userName: map['userName'] as String? ?? '',
    providerName: map['providerName'] as String? ?? '',
    reason: map['reason'] as String? ?? '',
    description: map['description'] as String? ?? '',
    status: ComplaintStatus.values.firstWhere(
      (s) => s.name == map['status'],
      orElse: () => ComplaintStatus.open,
    ),
    adminReply: map['adminReply'] as String? ?? '',
    createdAt: parseDate(map['createdAt']),
  );

  Complaint copyWith({ComplaintStatus? status, String? adminReply}) =>
      Complaint(
        id: id,
        userId: userId,
        providerId: providerId,
        bookingId: bookingId,
        userName: userName,
        providerName: providerName,
        reason: reason,
        description: description,
        status: status ?? this.status,
        adminReply: adminReply ?? this.adminReply,
        createdAt: createdAt,
      );
}
