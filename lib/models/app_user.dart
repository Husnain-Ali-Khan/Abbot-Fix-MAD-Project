import '../core/constants.dart';
import 'model_helpers.dart';

/// Firestore collection: `users`
/// Document ID = Firebase Auth UID (created after OTP login).
class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.phone,
    required this.role,
    this.photoUrl,
    this.fcmToken,
    this.isBlocked = false,
    this.createdAt,
  });

  final String uid;
  final String name;
  final String phone; // +92 format
  final UserRole role;
  final String? photoUrl;
  final String? fcmToken; // push notification token
  final bool isBlocked;
  final DateTime? createdAt;

  Map<String, dynamic> toMap() => {
    'name': name,
    'phone': phone,
    'role': role.value,
    'photoUrl': photoUrl,
    'fcmToken': fcmToken,
    'isBlocked': isBlocked,
    'createdAt': createdAt?.toIso8601String(),
  };

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) => AppUser(
    uid: uid,
    name: map['name'] as String? ?? '',
    phone: map['phone'] as String? ?? '',
    role: UserRoleX.fromValue(map['role'] as String?),
    photoUrl: map['photoUrl'] as String?,
    fcmToken: map['fcmToken'] as String?,
    isBlocked: map['isBlocked'] as bool? ?? false,
    createdAt: parseDate(map['createdAt']),
  );

  AppUser copyWith({String? name, String? fcmToken, bool? isBlocked}) =>
      AppUser(
        uid: uid,
        name: name ?? this.name,
        phone: phone,
        role: role,
        photoUrl: photoUrl,
        fcmToken: fcmToken ?? this.fcmToken,
        isBlocked: isBlocked ?? this.isBlocked,
        createdAt: createdAt,
      );
}
