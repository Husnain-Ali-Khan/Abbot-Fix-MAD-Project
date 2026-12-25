import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
/// In DEMO MODE this holds sample data so every screen works before
/// Firebase is configured. The session and the demo data (registered
/// providers, bookings, per-booking chat, reviews, complaints) are
/// persisted on the phone with shared_preferences, so closing and
/// reopening the app does NOT log the user out or lose the flow.
///
/// One booking list is the single source of truth for all three
/// roles: a request created by the customer is the same booking the
/// provider accepts/rejects/completes and the admin sees in revenue.
class AppState extends ChangeNotifier {
  AppState() {
    _seed();
  }

  static const String _storageKey = 'abbotfix_state_v3';
  bool _restored = false;
  int _idCounter = 0;

  /// Unique ids even for objects created in the same millisecond
  /// (two bookings sharing an id would also share one chat).
  String _nextId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';

  void _seed() {
    services = DemoData.services();
    providers = DemoData.providers();
    reviews = DemoData.reviews();
    complaints = DemoData.complaints();
    bookings = _seedBookings();
    chatByBooking = {
      'demo-booking-old-1': [
        ChatMessage(
          id: 'demo-msg-1',
          bookingId: 'demo-booking-old-1',
          senderId: 'demo-barber-1',
          text: 'Assalam-o-Alaikum, main rastay mein hoon.',
          createdAt: DateTime.now().subtract(const Duration(minutes: 4)),
        ),
      ],
    };
  }

  // ------------------------------------------------------------ session
  String userId = '';
  String userName = '';
  String phone = '';
  UserRole role = UserRole.user;

  /// Provider profile id when signed in (or switched) as a provider.
  /// Null for customer/admin. This is what makes the provider
  /// dashboard show the REGISTERED provider instead of always the
  /// demo barber.
  String? myProviderId;

  // Last customer identity, so demo role-switching
  // customer -> provider -> customer returns to the same customer
  // (and the same My Bookings list).
  String _savedCustomerId = '';
  String _savedCustomerName = '';
  String _savedCustomerPhone = '';

  bool get isLoggedIn => userId.isNotEmpty && userName.isNotEmpty;
  bool get isDemoMode => FirebaseBootstrap.isDemoMode;

  /// User position. Demo = Abbottabad centre until real GPS is fetched.
  double userLat = AppConstants.abbottabadLat;
  double userLng = AppConstants.abbottabadLng;
  bool locationGranted = false;

  void setSession({
    required String name,
    required String phoneNumber,
    required UserRole userRole,
    String? uid,
    String? providerId,
  }) {
    userName = name;
    phone = phoneNumber;
    role = userRole;
    userId = uid ?? _uidForPhone(phoneNumber);
    myProviderId =
        userRole == UserRole.provider ? (providerId ?? userId) : null;
    if (userRole == UserRole.user) {
      _savedCustomerId = userId;
      _savedCustomerName = name;
      _savedCustomerPhone = phoneNumber;
    }
    _persist();
    notifyListeners();
  }

  static String _uidForPhone(String phoneNumber) =>
      'phone-${phoneNumber.replaceAll(RegExp(r'[^0-9]'), '')}';

  /// Clears the saved session (demo data is kept, so bookings and
  /// registered providers survive a logout/login on the same phone).
  void logout() {
    userId = '';
    userName = '';
    phone = '';
    role = UserRole.user;
    myProviderId = null;
    _savedCustomerId = '';
    _savedCustomerName = '';
    _savedCustomerPhone = '';
    _persist();
    notifyListeners();
  }

  // -------------------------------------------------------- role switch
  /// Demo role switch: become this provider (the one who received the
  /// request), so a single phone can run the whole flow end to end.
  void switchToProvider(ProviderProfile provider) {
    if (role == UserRole.user && isLoggedIn) {
      _savedCustomerId = userId;
      _savedCustomerName = userName;
      _savedCustomerPhone = phone;
    }
    userId = provider.uid;
    userName = provider.name;
    phone = provider.phone;
    role = UserRole.provider;
    myProviderId = provider.uid;
    // Opening the provider side counts as being online now.
    _updateProvider(provider.uid, (p) => p.copyWith(lastSeen: DateTime.now()));
    _persist();
    notifyListeners();
  }

  /// Switch back to the customer identity used before role switching.
  void switchToCustomer() {
    if (_savedCustomerId.isNotEmpty) {
      userId = _savedCustomerId;
      userName = _savedCustomerName;
      phone = _savedCustomerPhone;
    }
    role = UserRole.user;
    myProviderId = null;
    _persist();
    notifyListeners();
  }

  void switchToAdmin() {
    if (role == UserRole.user && isLoggedIn) {
      _savedCustomerId = userId;
      _savedCustomerName = userName;
      _savedCustomerPhone = phone;
    }
    userId = 'demo-admin';
    userName = 'Admin';
    role = UserRole.admin;
    myProviderId = null;
    _persist();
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

  /// Chat messages keyed by booking id — never one global list.
  late Map<String, List<ChatMessage>> chatByBooking;

  /// The signed-in provider's own profile, or null if this session
  /// has not registered as a provider.
  ProviderProfile? get myProviderProfileOrNull {
    final id = myProviderId;
    if (id == null) return null;
    for (final p in providers) {
      if (p.uid == id) return p;
    }
    return null;
  }

  /// Non-null convenience for screens that only open for a provider.
  /// Falls back to a blank profile (never silently to Ahmed Khan).
  ProviderProfile get myProviderProfile =>
      myProviderProfileOrNull ??
      ProviderProfile(
        uid: myProviderId ?? '',
        name: userName,
        phone: phone,
        serviceId: '',
      );

  ProviderProfile? providerById(String uid) {
    for (final p in providers) {
      if (p.uid == uid) return p;
    }
    return null;
  }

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

  /// Approved providers of a service, Online first, then Available,
  /// then nearest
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
          ProviderBadge.online => 0,
          ProviderBadge.available => 1,
          ProviderBadge.busy => 2,
          ProviderBadge.offline => 3,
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
          (p) => p.approvalStatus == ApprovalStatus.approved && !p.isBlocked,
        )
        .toList();
    final ranked = searchProviders(
      query,
      approved,
      serviceName: (id) => serviceById(id)?.name ?? id,
    );
    final list = ranked.map((r) => r.provider).toList();
    if (locationGranted) {
      list.sort((a, b) {
        final aScore = ranked.firstWhere((r) => r.provider.uid == a.uid).score;
        final bScore = ranked.firstWhere((r) => r.provider.uid == b.uid).score;
        if ((aScore - bScore).abs() > 0.2) return bScore.compareTo(aScore);
        return distanceTo(a).compareTo(distanceTo(b));
      });
    }
    return list;
  }

  List<Review> reviewsFor(String providerId) =>
      reviews.where((r) => r.providerId == providerId).toList();

  bool hasReviewForBooking(String bookingId) =>
      reviews.any((r) => r.bookingId == bookingId);

  // ----------------------------------------------------------- bookings
  /// Only the signed-in customer's bookings (My Bookings screen).
  List<Booking> get myBookings =>
      bookings.where((b) => b.userId == userId).toList();

  List<Booking> bookingsForProvider(String providerId) =>
      bookings.where((b) => b.providerId == providerId).toList();

  /// The pending request waiting for this provider, if any. This is
  /// how a real customer request reaches the provider dashboard.
  Booking? pendingRequestFor(String providerId) {
    for (final b in bookings) {
      if (b.providerId == providerId && b.status == BookingStatus.pending) {
        return b;
      }
    }
    return null;
  }

  /// The accepted/on-the-way/arrived job for this provider, if any.
  Booking? activeJobFor(String providerId) {
    for (final b in bookings) {
      if (b.providerId == providerId &&
          (b.status == BookingStatus.accepted ||
              b.status == BookingStatus.onTheWay ||
              b.status == BookingStatus.arrived)) {
        return b;
      }
    }
    return null;
  }

  Booking createRequest({
    required ProviderProfile provider,
    required String address,
    required String problem,
    String? customerId,
    String? customerName,
    String? customerPhone,
  }) {
    final distance = distanceTo(provider);
    final booking = Booking(
      id: _nextId('booking'),
      userId: customerId ?? (userId.isEmpty ? 'demo-user' : userId),
      providerId: provider.uid,
      serviceId: provider.serviceId,
      userName: customerName ?? (userName.isEmpty ? 'Customer' : userName),
      providerName: provider.name,
      userPhone: customerPhone ?? phone,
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
    _persist();
    notifyListeners();
    return booking;
  }

  void updateBooking(Booking updated) {
    bookings = [for (final b in bookings) b.id == updated.id ? updated : b];
    _updateProvider(updated.providerId, (p) {
      return switch (updated.status) {
        BookingStatus.pending => p.copyWith(hasPendingRequest: true),
        BookingStatus.accepted ||
        BookingStatus.onTheWay ||
        BookingStatus.arrived =>
          p.copyWith(
            hasPendingRequest: false,
            isOnJob: true,
          ),
        BookingStatus.completed ||
        BookingStatus.rejected ||
        BookingStatus.expired ||
        BookingStatus.cancelled =>
          p.copyWith(
            hasPendingRequest: false,
            isOnJob: false,
          ),
      };
    });
    _persist();
    notifyListeners();
  }

  Booking? bookingById(String id) {
    for (final b in bookings) {
      if (b.id == id) return b;
    }
    return null;
  }

  // Booking lifecycle — every transition updates the ONE booking, so
  // customer, provider and admin always see the same state.

  /// Customer leaves/cancels while waiting: the request is cancelled
  /// and the provider is freed (no longer Busy), so he can be
  /// requested again. Safe to call on an already-answered booking.
  void cancelRequest(String bookingId) {
    final booking = bookingById(bookingId);
    if (booking == null || booking.status != BookingStatus.pending) return;
    updateBooking(booking.copyWith(status: BookingStatus.cancelled));
  }

  void expireRequest(String bookingId) {
    final booking = bookingById(bookingId);
    if (booking == null || booking.status != BookingStatus.pending) return;
    updateBooking(booking.copyWith(status: BookingStatus.expired));
  }

  void acceptBooking(String bookingId, int etaMinutes) {
    final booking = bookingById(bookingId);
    if (booking == null || booking.status != BookingStatus.pending) return;
    updateBooking(
      booking.copyWith(
        status: BookingStatus.accepted,
        estimatedArrivalMinutes: etaMinutes,
      ),
    );
  }

  void rejectBooking(String bookingId) {
    final booking = bookingById(bookingId);
    if (booking == null || booking.status != BookingStatus.pending) return;
    updateBooking(booking.copyWith(status: BookingStatus.rejected));
  }

  void startJourney(String bookingId) {
    final booking = bookingById(bookingId);
    if (booking == null || booking.status != BookingStatus.accepted) return;
    updateBooking(booking.copyWith(status: BookingStatus.onTheWay));
  }

  void markArrived(String bookingId) {
    final booking = bookingById(bookingId);
    if (booking == null ||
        (booking.status != BookingStatus.accepted &&
            booking.status != BookingStatus.onTheWay)) {
      return;
    }
    updateBooking(booking.copyWith(status: BookingStatus.arrived));
  }

  /// Completing a job records the amount received on the booking.
  /// That amount is what provider earnings and admin revenue sum —
  /// there are no hardcoded earnings anywhere.
  void completeBooking(String bookingId, int amountReceived) {
    final booking = bookingById(bookingId);
    if (booking == null || booking.status == BookingStatus.completed) return;
    updateBooking(
      booking.copyWith(
        status: BookingStatus.completed,
        amountPaid: amountReceived,
        completedAt: DateTime.now(),
      ),
    );
    _updateProvider(
      booking.providerId,
      (p) => p.copyWith(totalJobs: p.totalJobs + 1),
    );
    _persist();
    notifyListeners();
  }

  // ------------------------------------------------------------ revenue
  List<Booking> completedBookings({String? providerId}) => bookings
      .where(
        (b) =>
            b.status == BookingStatus.completed &&
            (providerId == null || b.providerId == providerId),
      )
      .toList();

  /// Provider earnings = sum of amountPaid on his completed bookings.
  int providerEarnings(String providerId) => completedBookings(
        providerId: providerId,
      ).fold(0, (sum, b) => sum + (b.amountPaid ?? 0));

  /// Admin revenue = sum of amountPaid on ALL completed bookings.
  int get adminTotalRevenue =>
      completedBookings().fold(0, (sum, b) => sum + (b.amountPaid ?? 0));

  /// Last 6 months of revenue (oldest first), bucketed by the month
  /// each job was completed. Pass [providerId] for one provider,
  /// omit it for the admin (all providers) chart.
  List<({String month, int revenue})> monthlyRevenue({String? providerId}) {
    const names = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final now = DateTime.now();
    final buckets = <({String month, int revenue})>[];
    for (var i = 5; i >= 0; i--) {
      final monthDate = DateTime(now.year, now.month - i);
      var total = 0;
      for (final b in completedBookings(providerId: providerId)) {
        final done = b.completedAt ?? b.createdAt;
        if (done != null &&
            done.year == monthDate.year &&
            done.month == monthDate.month) {
          total += b.amountPaid ?? 0;
        }
      }
      buckets.add((month: names[monthDate.month - 1], revenue: total));
    }
    return buckets;
  }

  int earningsThisMonth(String providerId) =>
      monthlyRevenue(providerId: providerId).last.revenue;

  // -------------------------------------------------------------- chat
  List<ChatMessage> messagesForBooking(String bookingId) =>
      List.unmodifiable(chatByBooking[bookingId] ?? const []);

  void sendChatMessage(String bookingId, String text) {
    final booking = bookingById(bookingId);
    final message = ChatMessage(
      id: _nextId('msg'),
      bookingId: bookingId,
      senderId: userId.isEmpty ? (booking?.userId ?? 'me') : userId,
      text: text,
      createdAt: DateTime.now(),
    );
    chatByBooking = {
      ...chatByBooking,
      bookingId: [...(chatByBooking[bookingId] ?? const []), message],
    };
    _persist();
    notifyListeners();
  }

  /// Demo-only auto-reply from the other side of THIS booking.
  void receiveDemoReply(String bookingId) {
    final booking = bookingById(bookingId);
    if (booking == null) return;
    final otherId =
        userId == booking.providerId ? booking.userId : booking.providerId;
    final message = ChatMessage(
      id: _nextId('msg-reply'),
      bookingId: bookingId,
      senderId: otherId,
      text: 'Theek hai bhai, main pohanch raha hoon.',
      createdAt: DateTime.now(),
    );
    chatByBooking = {
      ...chatByBooking,
      bookingId: [...(chatByBooking[bookingId] ?? const []), message],
    };
    _persist();
    notifyListeners();
  }

  // ------------------------------------------------------------ reviews
  void addReview(Review review) {
    if (hasReviewForBooking(review.bookingId)) return;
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
    _persist();
    notifyListeners();
  }

  void addComplaint(Complaint complaint) {
    complaints = [complaint, ...complaints];
    _persist();
    notifyListeners();
  }

  // ------------------------------------------------------------- admin
  List<ProviderProfile> get pendingProviders => providers
      .where((p) => p.approvalStatus == ApprovalStatus.pending)
      .toList();

  void setApproval(String providerUid, ApprovalStatus status) {
    _updateProvider(providerUid, (p) => p.copyWith(approvalStatus: status));
    _persist();
    notifyListeners();
  }

  void setProviderBlocked(String providerUid, bool blocked) {
    _updateProvider(providerUid, (p) => p.copyWith(isBlocked: blocked));
    _persist();
    notifyListeners();
  }

  void addService(ServiceCategory service) {
    services = [...services, service];
    _persist();
    notifyListeners();
  }

  void toggleServiceActive(String serviceId) {
    services = [
      for (final s in services)
        s.id == serviceId ? s.copyWith(isActive: !s.isActive) : s,
    ];
    _persist();
    notifyListeners();
  }

  void resolveComplaint(String complaintId, String reply) {
    complaints = [
      for (final c in complaints)
        c.id == complaintId
            ? c.copyWith(status: ComplaintStatus.resolved, adminReply: reply)
            : c,
    ];
    _persist();
    notifyListeners();
  }

  // ----------------------------------------------------------- provider
  /// Saves a provider registration. The profile enters the providers
  /// list as pending, so it appears in the Admin approval queue, and
  /// becomes this session's own profile for the dashboard.
  /// Re-registering keeps the existing approval/rating/job counters.
  ProviderProfile registerProvider(ProviderProfile profile) {
    final existing = providerById(profile.uid);
    final saved = existing == null
        ? profile
        : profile.copyWith(
            approvalStatus: existing.approvalStatus,
            ratingAvg: existing.ratingAvg,
            totalReviews: existing.totalReviews,
            totalJobs: existing.totalJobs,
            isBlocked: existing.isBlocked,
          );
    providers = existing == null
        ? [...providers, saved]
        : [for (final p in providers) p.uid == saved.uid ? saved : p];
    myProviderId = saved.uid;
    role = UserRole.provider;
    _persist();
    notifyListeners();
    return saved;
  }

  /// Inserts/replaces a provider profile loaded from Firestore and
  /// (optionally) makes it this session's own profile.
  void upsertProvider(ProviderProfile profile, {bool makeMine = false}) {
    final exists = providerById(profile.uid) != null;
    providers = exists
        ? [for (final p in providers) p.uid == profile.uid ? profile : p]
        : [...providers, profile];
    if (makeMine) myProviderId = profile.uid;
    _persist();
    notifyListeners();
  }

  void setMyAvailability(bool on, {bool? hasInternet}) {
    final me = myProviderProfileOrNull;
    if (me == null) return;
    _updateProvider(
      me.uid,
      (p) => p.copyWith(
        availabilityOn: on,
        availableUntil:
            on ? DateTime.now().add(AppConstants.availabilityDuration) : null,
        lastSeen: DateTime.now(),
        hasInternet: hasInternet ?? p.hasInternet,
      ),
    );
    _persist();
    notifyListeners();
  }

  /// Presence heartbeat tick (called by a timer on the dashboard).
  /// Fresh heartbeat = currently in the app; [hasInternet] is the
  /// live connectivity check for the signed-in provider.
  void heartbeatTick({bool? hasInternet}) {
    final me = myProviderProfileOrNull;
    if (me == null) return;
    _updateProvider(
      me.uid,
      (p) => p.copyWith(
        lastSeen: DateTime.now(),
        hasInternet: hasInternet ?? p.hasInternet,
      ),
    );
    notifyListeners();
  }

  /// Demo aid only: creates a real pending booking from the demo
  /// customer to me, so Simulate exercises the same accept/reject/
  /// complete path as a genuine customer request.
  Booking? simulateIncomingRequest() {
    final me = myProviderProfileOrNull;
    if (me == null) return null;
    final existing = pendingRequestFor(me.uid);
    if (existing != null) return existing;
    return createRequest(
      provider: me,
      address: 'Mandian, Abbottabad',
      problem: 'Beard + haircut at home',
      customerId: 'demo-user',
      customerName: 'Ali Khan',
      customerPhone: '+923001234567',
    );
  }

  /// Restores the original sample data (session is kept). Useful
  /// before a viva/demo run. Registered providers are removed.
  void resetDemoData() {
    _seed();
    _persist();
    notifyListeners();
  }

  void _updateProvider(
    String uid,
    ProviderProfile Function(ProviderProfile) change,
  ) {
    providers = [for (final p in providers) p.uid == uid ? change(p) : p];
  }

  // -------------------------------------------------------- persistence
  Map<String, dynamic> _encodeState() => {
        'version': 3,
        'session': {
          'userId': userId,
          'userName': userName,
          'phone': phone,
          'role': role.value,
          'myProviderId': myProviderId,
          'savedCustomerId': _savedCustomerId,
          'savedCustomerName': _savedCustomerName,
          'savedCustomerPhone': _savedCustomerPhone,
        },
        'services': [
          for (final s in services) {'id': s.id, ...s.toMap()},
        ],
        'providers': [
          for (final p in providers) {'uid': p.uid, ...p.toMap()},
        ],
        'bookings': [
          for (final b in bookings) {'id': b.id, ...b.toMap()},
        ],
        'reviews': [
          for (final r in reviews) {'id': r.id, ...r.toMap()},
        ],
        'complaints': [
          for (final c in complaints) {'id': c.id, ...c.toMap()},
        ],
        'chats': {
          for (final entry in chatByBooking.entries)
            entry.key: [
              for (final m in entry.value) {'id': m.id, ...m.toMap()},
            ],
        },
      };

  void _persist() {
    unawaited(persistNow().catchError((_) {}));
  }

  /// Writes session + demo data to shared_preferences.
  Future<void> persistNow() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_encodeState()));
  }

  /// Restores session + demo data saved by a previous run.
  /// Safe to call more than once; later calls do nothing.
  Future<void> restore() async {
    if (_restored) return;
    _restored = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);

      List<Map<String, dynamic>> rows(String key) =>
          (map[key] as List<dynamic>? ?? const [])
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();

      final session = map['session'] is Map
          ? Map<String, dynamic>.from(map['session'] as Map)
          : <String, dynamic>{};
      userId = session['userId'] as String? ?? '';
      userName = session['userName'] as String? ?? '';
      phone = session['phone'] as String? ?? '';
      role = UserRoleX.fromValue(session['role'] as String?);
      myProviderId = session['myProviderId'] as String?;
      _savedCustomerId = session['savedCustomerId'] as String? ?? '';
      _savedCustomerName = session['savedCustomerName'] as String? ?? '';
      _savedCustomerPhone = session['savedCustomerPhone'] as String? ?? '';

      final loadedServices = rows('services')
          .map((e) => ServiceCategory.fromMap(e['id'] as String? ?? '', e))
          .toList();
      if (loadedServices.isNotEmpty) services = loadedServices;

      final now = DateTime.now();
      final loadedProviders = rows('providers').map((e) {
        var profile = ProviderProfile.fromMap(e['uid'] as String? ?? '', e);
        // Keep the built-in demo providers usable after a restart:
        // refresh the 4-hour availability window so switch-ON demo
        // providers do not expire. Preserve a stale heartbeat on
        // purpose: that provider is the "Available" example (switch
        // ON + internet, not in the app) and must not turn Online.
        // A fresh heartbeat stays fresh (Online example).
        if (profile.uid.startsWith('demo-') && profile.availabilityOn) {
          final wasInApp = profile.isInApp;
          profile = profile.copyWith(
            lastSeen: wasInApp ? now : profile.lastSeen,
            availableUntil: now.add(const Duration(hours: 3)),
          );
        }
        return profile;
      }).toList();
      if (loadedProviders.isNotEmpty) providers = loadedProviders;

      var loadedBookings = rows(
        'bookings',
      ).map((e) => Booking.fromMap(e['id'] as String? ?? '', e)).toList();
      // Expire stale pending requests and free their providers, so a
      // request abandoned in a previous run never locks a provider
      // as Busy forever.
      loadedBookings = [
        for (final b in loadedBookings)
          if (b.isExpired) b.copyWith(status: BookingStatus.expired) else b,
      ];
      if (loadedBookings.isNotEmpty) bookings = loadedBookings;
      providers = [
        for (final p in providers)
          p.copyWith(
            hasPendingRequest: bookings.any(
              (b) => b.providerId == p.uid && b.status == BookingStatus.pending,
            ),
            isOnJob: bookings.any(
              (b) =>
                  b.providerId == p.uid &&
                  (b.status == BookingStatus.accepted ||
                      b.status == BookingStatus.onTheWay ||
                      b.status == BookingStatus.arrived),
            ),
          ),
      ];

      reviews = rows(
        'reviews',
      ).map((e) => Review.fromMap(e['id'] as String? ?? '', e)).toList();
      complaints = rows(
        'complaints',
      ).map((e) => Complaint.fromMap(e['id'] as String? ?? '', e)).toList();

      final chats = map['chats'] is Map
          ? Map<String, dynamic>.from(map['chats'] as Map)
          : <String, dynamic>{};
      chatByBooking = {
        for (final entry in chats.entries)
          entry.key: (entry.value as List<dynamic>? ?? const [])
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .map((e) => ChatMessage.fromMap(e['id'] as String? ?? '', e))
              .toList(),
      };
      notifyListeners();
    } catch (_) {
      // Corrupt/old saved state: keep the seeded demo data and let
      // the user log in again instead of crashing on splash.
    }
  }

  List<Booking> _seedBookings() {
    final now = DateTime.now();
    return [
      Booking(
        id: 'demo-booking-old-1',
        userId: 'demo-user',
        providerId: 'demo-barber-1',
        serviceId: 'barber',
        userName: 'Ali Khan',
        providerName: 'Ahmed Khan',
        userPhone: '+923001234567',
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
