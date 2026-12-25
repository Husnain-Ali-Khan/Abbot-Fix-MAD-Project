import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../core/fuzzy_search.dart';
import '../core/utils.dart';
import '../models/booking.dart';
import '../models/chat_message.dart';
import '../models/complaint.dart';
import '../models/provider_profile.dart';
import '../models/review.dart';
import '../models/service_category.dart';
import 'demo_data.dart';
import 'firebase_bootstrap.dart';

/// Central app state (Provider package).
///
/// In DEMO MODE this holds sample data in memory so every screen works
/// before Firebase is configured. With Firebase live, screens should
/// read from FirestoreService/BookingService streams instead - the
/// models and method names here mirror those services on purpose.
class AppState extends ChangeNotifier {
  AppState() {
    services = DemoData.services();
    providers = DemoData.providers();
    reviews = DemoData.reviews();
    complaints = DemoData.complaints();
    bookings = _seedBookings();
  }

  // ------------------------------------------------------------ session
  String userName = '';
  String phone = '';
  UserRole role = UserRole.user;
  bool get isDemoMode => FirebaseBootstrap.isDemoMode;

  /// User position. Demo = Abbottabad centre until real GPS is fetched.
  double userLat = AppConstants.abbottabadLat;
  double userLng = AppConstants.abbottabadLng;
  bool locationGranted = false;

  void setSession({
    required String name,
    required String phoneNumber,
    required UserRole userRole,
  }) {
    userName = name;
    phone = phoneNumber;
    role = userRole;
    notifyListeners();
  }

  void setUserLocation(double lat, double lng) {
    userLat = lat;
    userLng = lng;
    locationGranted = true;
    notifyListeners();
  }

  // --------------------------------------------------------------- data
  late List<ServiceCategory> services;
  late List<ProviderProfile> providers;
  late List<Booking> bookings;
  late List<Review> reviews;
  late List<Complaint> complaints;
  final List<ChatMessage> chatMessages = [
    ChatMessage(
      id: 'demo-msg-1',
      senderId: 'provider',
      text: 'Assalam-o-Alaikum, main rastay mein hoon.',
      createdAt: DateTime.now().subtract(const Duration(minutes: 4)),
    ),
  ];

  /// The signed-in provider in demo mode (first approved barber).
  ProviderProfile get myProviderProfile => providers.firstWhere(
    (p) => p.uid == 'demo-barber-1',
    orElse: () => providers.first,
  );

  ServiceCategory? serviceById(String id) {
    for (final s in services) {
      if (s.id == id) return s;
    }
    return null;
  }

  double distanceTo(ProviderProfile provider) {
    final lat = provider.effectiveLat;
    final lng = provider.effectiveLng;
    if (lat == null || lng == null) return 0;
    return distanceKmBetween(userLat, userLng, lat, lng);
  }

  /// Approved providers of a service, Available first, then nearest
  /// (only when location is on — otherwise best rated), then best
  /// rated. This ranking is a selling point vs Google.
  List<ProviderProfile> providersForService(
    String serviceId, {
    bool sortByDistance = true,
  }) {
    final list = providers
        .where(
          (p) =>
              p.serviceId == serviceId &&
              p.approvalStatus == ApprovalStatus.approved &&
              !p.isBlocked,
        )
        .toList();
    int badgeRank(ProviderBadge b) => switch (b) {
      ProviderBadge.available => 0,
      ProviderBadge.busy => 1,
      ProviderBadge.offline => 2,
    };
    list.sort((a, b) {
      final byBadge = badgeRank(a.badge).compareTo(badgeRank(b.badge));
      if (byBadge != 0) return byBadge;
      if (sortByDistance) {
        final byDistance = distanceTo(a).compareTo(distanceTo(b));
        if (byDistance != 0) return byDistance;
      }
      return b.ratingAvg.compareTo(a.ratingAvg);
    });
    return list;
  }

  /// All approved providers matching a (possibly misspelled) query
  /// against provider name, area or service — ranked by relevance,
  /// then by distance when location is on.
  List<ProviderProfile> providersMatching(String query) {
    final approved = providers
        .where(
          (p) =>
              p.approvalStatus == ApprovalStatus.approved && !p.isBlocked,
        )
        .toList();
    final ranked = searchProviders(
      query,
      approved,
      serviceName: (id) => serviceById(id)?.name ?? id,
    );
    final list = ranked.map((r) => r.provider).toList();
    if (locationGranted) {
      // Keep relevance first, but break near-ties by distance.
      list.sort((a, b) {
        final aScore = ranked
            .firstWhere((r) => r.provider.uid == a.uid)
            .score;
        final bScore = ranked
            .firstWhere((r) => r.provider.uid == b.uid)
            .score;
        if ((aScore - bScore).abs() > 0.2) return bScore.compareTo(aScore);
        return distanceTo(a).compareTo(distanceTo(b));
      });
    }
    return list;
  }

  List<Review> reviewsFor(String providerId) =>
      reviews.where((r) => r.providerId == providerId).toList();

  // ----------------------------------------------------------- bookings
  Booking createRequest({
    required ProviderProfile provider,
    required String address,
    required String problem,
  }) {
    final distance = distanceTo(provider);
    final booking = Booking(
      id: 'booking-${DateTime.now().millisecondsSinceEpoch}',
      userId: 'demo-user',
      providerId: provider.uid,
      serviceId: provider.serviceId,
      userName: userName.isEmpty ? 'Customer' : userName,
      providerName: provider.name,
      address: address,
      userLat: userLat,
      userLng: userLng,
      distanceKm: distance,
      visitingCharges: visitingCharges(distance),
      problem: problem,
      status: BookingStatus.pending,
      requestExpiresAt: DateTime.now().add(AppConstants.requestWindow),
      createdAt: DateTime.now(),
    );
    bookings = [booking, ...bookings];
    _updateProvider(provider.uid, (p) => p.copyWith(hasPendingRequest: true));
    notifyListeners();
    return booking;
  }

  void updateBooking(Booking updated) {
    bookings = [for (final b in bookings) b.id == updated.id ? updated : b];
    // Keep the provider badge in sync with the booking state.
    _updateProvider(updated.providerId, (p) {
      return switch (updated.status) {
        BookingStatus.pending => p.copyWith(hasPendingRequest: true),
        BookingStatus.accepted ||
        BookingStatus.onTheWay ||
        BookingStatus.arrived => p.copyWith(
          hasPendingRequest: false,
          isOnJob: true,
        ),
        BookingStatus.completed ||
        BookingStatus.rejected ||
        BookingStatus.expired ||
        BookingStatus.cancelled => p.copyWith(
          hasPendingRequest: false,
          isOnJob: false,
        ),
      };
    });
    notifyListeners();
  }

  Booking? bookingById(String id) {
    for (final b in bookings) {
      if (b.id == id) return b;
    }
    return null;
  }

  // -------------------------------------------------------------- chat
  void sendChatMessage(String text) {
    chatMessages.add(
      ChatMessage(
        id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
        senderId: 'me',
        text: text,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  /// Demo-only auto-reply so chat feels alive without a second phone.
  void receiveDemoReply() {
    chatMessages.add(
      ChatMessage(
        id: 'msg-reply-${DateTime.now().millisecondsSinceEpoch}',
        senderId: 'provider',
        text: 'Theek hai bhai, main pohanch raha hoon.',
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  // ------------------------------------------------------------ reviews
  void addReview(Review review) {
    reviews = [review, ...reviews];
    _updateProvider(review.providerId, (p) {
      final newCount = p.totalReviews + 1;
      final newAvg =
          ((p.ratingAvg * p.totalReviews) + review.rating) / newCount;
      return p.copyWith(
        ratingAvg: double.parse(newAvg.toStringAsFixed(2)),
        totalReviews: newCount,
      );
    });
    notifyListeners();
  }

  // ------------------------------------------------------------- admin
  void setApproval(String providerUid, ApprovalStatus status) {
    _updateProvider(providerUid, (p) => p.copyWith(approvalStatus: status));
    notifyListeners();
  }

  void setProviderBlocked(String providerUid, bool blocked) {
    _updateProvider(providerUid, (p) => p.copyWith(isBlocked: blocked));
    notifyListeners();
  }

  void addService(ServiceCategory service) {
    services = [...services, service];
    notifyListeners();
  }

  void toggleServiceActive(String serviceId) {
    services = [
      for (final s in services)
        s.id == serviceId ? s.copyWith(isActive: !s.isActive) : s,
    ];
    notifyListeners();
  }

  void resolveComplaint(String complaintId, String reply) {
    complaints = [
      for (final c in complaints)
        c.id == complaintId
            ? c.copyWith(status: ComplaintStatus.resolved, adminReply: reply)
            : c,
    ];
    notifyListeners();
  }

  // ----------------------------------------------------------- provider
  void setMyAvailability(bool on) {
    _updateProvider(
      myProviderProfile.uid,
      (p) => p.copyWith(
        availabilityOn: on,
        availableUntil: on
            ? DateTime.now().add(AppConstants.availabilityDuration)
            : null,
        lastSeen: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  /// Presence heartbeat tick (called by a timer on the dashboard).
  void heartbeatTick() {
    _updateProvider(
      myProviderProfile.uid,
      (p) => p.copyWith(lastSeen: DateTime.now()),
    );
    notifyListeners();
  }

  void _updateProvider(
    String uid,
    ProviderProfile Function(ProviderProfile) change,
  ) {
    providers = [for (final p in providers) p.uid == uid ? change(p) : p];
  }

  List<Booking> _seedBookings() {
    final now = DateTime.now();
    return [
      Booking(
        id: 'demo-booking-old-1',
        userId: 'demo-user',
        providerId: 'demo-barber-1',
        serviceId: 'barber',
        userName: 'Customer',
        providerName: 'Ahmed Khan',
        address: 'Mandian, Abbottabad',
        userLat: AppConstants.abbottabadLat,
        userLng: AppConstants.abbottabadLng,
        distanceKm: 1.4,
        visitingCharges: 300,
        problem: 'Beard + haircut at home',
        status: BookingStatus.completed,
        amountPaid: 1500,
        createdAt: now.subtract(const Duration(days: 3)),
        completedAt: now.subtract(const Duration(days: 3)),
      ),
      Booking(
        id: 'demo-booking-old-3',
        userId: 'demo-user-7',
        providerId: 'demo-plumber-1',
        serviceId: 'plumber',
        userName: 'Sara',
        providerName: 'Muhammad Asif',
        address: 'Nawanshehr, Abbottabad',
        userLat: AppConstants.abbottabadLat,
        userLng: AppConstants.abbottabadLng,
        distanceKm: 4.6,
        visitingCharges: 1000,
        problem: 'Kitchen leakage',
        status: BookingStatus.completed,
        amountPaid: 3500,
        createdAt: now.subtract(const Duration(days: 1)),
        completedAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }
}
