import '../core/constants.dart';
import 'model_helpers.dart';

/// Firestore collection: `bookings` - the heart of the app.
///
/// One document is created when a user taps "Send Request".
/// It starts as `pending` with a 3-minute expiry, then moves through
/// accepted -> onTheWay -> arrived -> completed.
class Booking {
  const Booking({
    required this.id,
    required this.userId,
    required this.providerId,
    required this.serviceId,
    required this.userName,
    required this.providerName,
    this.userPhone = '',
    required this.address,
    required this.userLat,
    required this.userLng,
    required this.distanceKm,
    required this.visitingCharges,
    this.problem = '',
    this.problemPhotoUrl,
    this.status = BookingStatus.pending,
    this.requestExpiresAt,
    this.estimatedArrivalMinutes,
    this.providerLat,
    this.providerLng,
    this.providerLocationUpdatedAt,
    this.amountPaid,
    this.createdAt,
    this.completedAt,
  });

  final String id;
  final String userId;
  final String providerId;
  final String serviceId;

  // Names are copied into the booking so lists load fast and old
  // bookings still read correctly if a profile name changes later.
  final String userName;
  final String providerName;

  /// Customer phone. Shown to the provider only after he accepts.
  final String userPhone;

  final String address;

  /// Exact user location. Shared with the provider ONLY after he accepts
  /// (enforced in UI + Firestore rules).
  final double userLat;
  final double userLng;

  final double distanceKm;

  /// Locked at request time so later formula changes do not
  /// change old bookings.
  final int visitingCharges;

  final String problem;
  final String? problemPhotoUrl;
  final BookingStatus status;

  /// Pending requests expire 3 minutes after creation.
  final DateTime? requestExpiresAt;

  /// Confirmed by the provider on Accept: 15 / 20 / 30 minutes.
  final int? estimatedArrivalMinutes;

  /// Live provider position during the journey.
  final double? providerLat;
  final double? providerLng;
  final DateTime? providerLocationUpdatedAt;

  /// Entered by the provider to close the job. Feeds revenue chart.
  final int? amountPaid;

  final DateTime? createdAt;
  final DateTime? completedAt;

  bool get isPending => status == BookingStatus.pending;

  bool get isExpired {
    if (!isPending) return false;
    final expiry = requestExpiresAt;
    return expiry != null && DateTime.now().isAfter(expiry);
  }

  Duration get timeLeftToRespond {
    final expiry = requestExpiresAt;
    if (expiry == null) return Duration.zero;
    final left = expiry.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'providerId': providerId,
        'serviceId': serviceId,
        'userName': userName,
        'providerName': providerName,
        'userPhone': userPhone,
        'address': address,
        'location': {'lat': userLat, 'lng': userLng},
        'distanceKm': distanceKm,
        'visitingCharges': visitingCharges,
        'problem': problem,
        'problemPhotoUrl': problemPhotoUrl,
        'status': status.value,
        'requestExpiresAt': requestExpiresAt?.toIso8601String(),
        'estimatedArrivalMinutes': estimatedArrivalMinutes,
        'providerLocation': (providerLat != null && providerLng != null)
            ? {'lat': providerLat, 'lng': providerLng}
            : null,
        'providerLocationUpdatedAt':
            providerLocationUpdatedAt?.toIso8601String(),
        'amountPaid': amountPaid,
        'createdAt': createdAt?.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
      };

  factory Booking.fromMap(String id, Map<String, dynamic> map) {
    final loc = parseLatLng(map['location']);
    final providerLoc = parseLatLng(map['providerLocation']);
    return Booking(
      id: id,
      userId: map['userId'] as String? ?? '',
      providerId: map['providerId'] as String? ?? '',
      serviceId: map['serviceId'] as String? ?? '',
      userName: map['userName'] as String? ?? '',
      providerName: map['providerName'] as String? ?? '',
      userPhone: map['userPhone'] as String? ?? '',
      address: map['address'] as String? ?? '',
      userLat: loc?.lat ?? AppConstants.abbottabadLat,
      userLng: loc?.lng ?? AppConstants.abbottabadLng,
      distanceKm: parseDouble(map['distanceKm']),
      visitingCharges: parseInt(map['visitingCharges']),
      problem: map['problem'] as String? ?? '',
      problemPhotoUrl: map['problemPhotoUrl'] as String?,
      status: BookingStatusX.fromValue(map['status'] as String?),
      requestExpiresAt: parseDate(map['requestExpiresAt']),
      estimatedArrivalMinutes: map['estimatedArrivalMinutes'] == null
          ? null
          : parseInt(map['estimatedArrivalMinutes']),
      providerLat: providerLoc?.lat,
      providerLng: providerLoc?.lng,
      providerLocationUpdatedAt: parseDate(map['providerLocationUpdatedAt']),
      amountPaid:
          map['amountPaid'] == null ? null : parseInt(map['amountPaid']),
      createdAt: parseDate(map['createdAt']),
      completedAt: parseDate(map['completedAt']),
    );
  }

  Booking copyWith({
    BookingStatus? status,
    int? estimatedArrivalMinutes,
    double? providerLat,
    double? providerLng,
    DateTime? providerLocationUpdatedAt,
    int? amountPaid,
    DateTime? completedAt,
  }) =>
      Booking(
        id: id,
        userId: userId,
        providerId: providerId,
        serviceId: serviceId,
        userName: userName,
        providerName: providerName,
        userPhone: userPhone,
        address: address,
        userLat: userLat,
        userLng: userLng,
        distanceKm: distanceKm,
        visitingCharges: visitingCharges,
        problem: problem,
        problemPhotoUrl: problemPhotoUrl,
        status: status ?? this.status,
        requestExpiresAt: requestExpiresAt,
        estimatedArrivalMinutes:
            estimatedArrivalMinutes ?? this.estimatedArrivalMinutes,
        providerLat: providerLat ?? this.providerLat,
        providerLng: providerLng ?? this.providerLng,
        providerLocationUpdatedAt:
            providerLocationUpdatedAt ?? this.providerLocationUpdatedAt,
        amountPaid: amountPaid ?? this.amountPaid,
        createdAt: createdAt,
        completedAt: completedAt ?? this.completedAt,
      );
}
