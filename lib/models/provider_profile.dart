import '../core/constants.dart';
import 'model_helpers.dart';

/// One item in a provider's own price list, e.g. Beard = Rs. 500.
class PriceItem {
  const PriceItem({required this.name, required this.price});

  final String name;
  final int price;

  Map<String, dynamic> toMap() => {'name': name, 'price': price};

  factory PriceItem.fromMap(Map<String, dynamic> map) => PriceItem(
        name: map['name'] as String? ?? '',
        price: parseInt(map['price']),
      );
}

enum ApprovalStatus { pending, approved, rejected }

extension ApprovalStatusX on ApprovalStatus {
  String get label => switch (this) {
        ApprovalStatus.pending => 'Pending approval',
        ApprovalStatus.approved => 'Approved',
        ApprovalStatus.rejected => 'Rejected',
      };

  static ApprovalStatus fromValue(String? v) => ApprovalStatus.values
      .firstWhere((s) => s.name == v, orElse: () => ApprovalStatus.pending);
}

/// Firestore collection: `providers`
/// Document ID = same UID as the `users` document, so both documents
/// link together without extra searching.
class ProviderProfile {
  const ProviderProfile({
    required this.uid,
    required this.name,
    required this.phone,
    required this.serviceId,
    this.description = '',
    this.experienceYears = 0,
    this.priceList = const [],
    this.cnic = '',
    this.cnicPhotoUrl,
    this.shopName,
    this.shopAddress,
    this.shopLat,
    this.shopLng,
    this.shopPhotoUrl,
    this.openingTime,
    this.closingTime,
    this.area = '',
    this.photoUrl,
    this.workPhotoUrls = const [],
    this.approvalStatus = ApprovalStatus.pending,
    this.availabilityOn = false,
    this.availableUntil,
    this.lastSeen,
    this.hasInternet = true,
    this.currentLat,
    this.currentLng,
    this.hasPendingRequest = false,
    this.isOnJob = false,
    this.isBlocked = false,
    this.ratingAvg = 0,
    this.totalReviews = 0,
    this.totalJobs = 0,
  });

  final String uid;
  final String name;
  final String phone;
  final String serviceId; // links to services collection
  final String description;
  final int experienceYears;
  final List<PriceItem> priceList;
  final String cnic;
  final String? cnicPhotoUrl; // private - Admin only (security rules)

  // Shop is optional: many karigars work from home.
  final String? shopName;
  final String? shopAddress;
  final double? shopLat;
  final double? shopLng;
  final String? shopPhotoUrl;
  final String? openingTime;
  final String? closingTime;

  final String area; // e.g. Mandian, Jinnahabad, Supply
  final String? photoUrl;
  final List<String> workPhotoUrls;

  final ApprovalStatus approvalStatus;

  /// Provider's own availability switch.
  final bool availabilityOn;

  /// Availability auto-expires at this time (4 hours after switching on).
  final DateTime? availableUntil;

  /// Presence heartbeat - updated about every 30 seconds while app is open.
  /// Fresh heartbeat = provider is currently IN the app.
  final DateTime? lastSeen;

  /// Whether the provider's device has internet/network access.
  /// Checked live for the signed-in provider (connectivity_plus);
  /// stored/simulated for other/demo providers. Default true so old
  /// saved data keeps working.
  final bool hasInternet;

  /// Last known position, used for distance/visiting charges.
  /// Falls back to shop location when not set.
  final double? currentLat;
  final double? currentLng;

  /// True while a 3-minute request is waiting for his answer.
  /// Locks him as Busy so two users cannot book him at the same time.
  final bool hasPendingRequest;
  final bool isOnJob;
  final bool isBlocked;

  // Stored directly so lists load fast without counting all reviews.
  final double ratingAvg;
  final int totalReviews;
  final int totalJobs;

  bool get hasShop => shopName != null && shopLat != null && shopLng != null;

  double? get effectiveLat => currentLat ?? shopLat;
  double? get effectiveLng => currentLng ?? shopLng;

  /// In the app right now = heartbeat is fresh (<= 1 minute).
  /// This is only one part of the Online badge; the availability
  /// switch and internet are also required.
  bool get isInApp {
    final seen = lastSeen;
    if (seen == null) return false;
    return DateTime.now().difference(seen) <= AppConstants.offlineAfter;
  }

  /// Kept as an alias: fresh heartbeat means currently in the app.
  bool get isOnline => isInApp;

  /// Availability switch is on and not expired.
  bool get isAvailabilityActive {
    if (!availabilityOn) return false;
    final until = availableUntil;
    if (until == null) return true;
    return DateTime.now().isBefore(until);
  }

  /// The one badge customers see. Priority:
  /// Busy > Online > Available > Offline.
  ///
  /// Online: switch ON + internet + currently in the app.
  /// Available: switch ON + internet, not in the app (request can
  /// still reach him by push notification in real mode).
  /// In the app but no internet = Offline (unreachable).
  ProviderBadge get badge {
    if (approvalStatus != ApprovalStatus.approved || isBlocked) {
      return ProviderBadge.offline;
    }
    if (isOnJob || hasPendingRequest) return ProviderBadge.busy;
    if (!isAvailabilityActive || !hasInternet) {
      return ProviderBadge.offline;
    }
    return isInApp ? ProviderBadge.online : ProviderBadge.available;
  }

  /// Both Online and Available providers can receive requests.
  bool get canReceiveRequest =>
      badge == ProviderBadge.online || badge == ProviderBadge.available;

  Map<String, dynamic> toMap() => {
        'name': name,
        'phone': phone,
        'serviceId': serviceId,
        'description': description,
        'experienceYears': experienceYears,
        'priceList': priceList.map((p) => p.toMap()).toList(),
        'cnic': cnic,
        'cnicPhotoUrl': cnicPhotoUrl,
        'shopName': shopName,
        'shopAddress': shopAddress,
        'shopLocation': (shopLat != null && shopLng != null)
            ? {'lat': shopLat, 'lng': shopLng}
            : null,
        'shopPhotoUrl': shopPhotoUrl,
        'openingTime': openingTime,
        'closingTime': closingTime,
        'area': area,
        'photoUrl': photoUrl,
        'workPhotoUrls': workPhotoUrls,
        'approvalStatus': approvalStatus.name,
        'availabilityOn': availabilityOn,
        'availableUntil': availableUntil?.toIso8601String(),
        'lastSeen': lastSeen?.toIso8601String(),
        'hasInternet': hasInternet,
        'location': (currentLat != null && currentLng != null)
            ? {'lat': currentLat, 'lng': currentLng}
            : null,
        'hasPendingRequest': hasPendingRequest,
        'isOnJob': isOnJob,
        'isBlocked': isBlocked,
        'ratingAvg': ratingAvg,
        'totalReviews': totalReviews,
        'totalJobs': totalJobs,
      };

  factory ProviderProfile.fromMap(String uid, Map<String, dynamic> map) {
    final shop = parseLatLng(map['shopLocation']);
    final loc = parseLatLng(map['location']);
    final rawPrices = map['priceList'] as List<dynamic>? ?? const [];
    return ProviderProfile(
      uid: uid,
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      serviceId: map['serviceId'] as String? ?? '',
      description: map['description'] as String? ?? '',
      experienceYears: parseInt(map['experienceYears']),
      priceList: rawPrices
          .whereType<Map>()
          .map((e) => PriceItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      cnic: map['cnic'] as String? ?? '',
      cnicPhotoUrl: map['cnicPhotoUrl'] as String?,
      shopName: map['shopName'] as String?,
      shopAddress: map['shopAddress'] as String?,
      shopLat: shop?.lat,
      shopLng: shop?.lng,
      shopPhotoUrl: map['shopPhotoUrl'] as String?,
      openingTime: map['openingTime'] as String?,
      closingTime: map['closingTime'] as String?,
      area: map['area'] as String? ?? '',
      photoUrl: map['photoUrl'] as String?,
      workPhotoUrls:
          (map['workPhotoUrls'] as List<dynamic>? ?? const []).cast<String>(),
      approvalStatus: ApprovalStatusX.fromValue(
        map['approvalStatus'] as String?,
      ),
      availabilityOn: map['availabilityOn'] as bool? ?? false,
      availableUntil: parseDate(map['availableUntil']),
      lastSeen: parseDate(map['lastSeen']),
      hasInternet: map['hasInternet'] as bool? ?? true,
      currentLat: loc?.lat,
      currentLng: loc?.lng,
      hasPendingRequest: map['hasPendingRequest'] as bool? ?? false,
      isOnJob: map['isOnJob'] as bool? ?? false,
      isBlocked: map['isBlocked'] as bool? ?? false,
      ratingAvg: parseDouble(map['ratingAvg']),
      totalReviews: parseInt(map['totalReviews']),
      totalJobs: parseInt(map['totalJobs']),
    );
  }

  ProviderProfile copyWith({
    String? description,
    List<PriceItem>? priceList,
    ApprovalStatus? approvalStatus,
    bool? availabilityOn,
    DateTime? availableUntil,
    DateTime? lastSeen,
    bool? hasInternet,
    double? currentLat,
    double? currentLng,
    bool? hasPendingRequest,
    bool? isOnJob,
    bool? isBlocked,
    double? ratingAvg,
    int? totalReviews,
    int? totalJobs,
  }) =>
      ProviderProfile(
        uid: uid,
        name: name,
        phone: phone,
        serviceId: serviceId,
        description: description ?? this.description,
        experienceYears: experienceYears,
        priceList: priceList ?? this.priceList,
        cnic: cnic,
        cnicPhotoUrl: cnicPhotoUrl,
        shopName: shopName,
        shopAddress: shopAddress,
        shopLat: shopLat,
        shopLng: shopLng,
        shopPhotoUrl: shopPhotoUrl,
        openingTime: openingTime,
        closingTime: closingTime,
        area: area,
        photoUrl: photoUrl,
        workPhotoUrls: workPhotoUrls,
        approvalStatus: approvalStatus ?? this.approvalStatus,
        availabilityOn: availabilityOn ?? this.availabilityOn,
        availableUntil: availableUntil ?? this.availableUntil,
        lastSeen: lastSeen ?? this.lastSeen,
        hasInternet: hasInternet ?? this.hasInternet,
        currentLat: currentLat ?? this.currentLat,
        currentLng: currentLng ?? this.currentLng,
        hasPendingRequest: hasPendingRequest ?? this.hasPendingRequest,
        isOnJob: isOnJob ?? this.isOnJob,
        isBlocked: isBlocked ?? this.isBlocked,
        ratingAvg: ratingAvg ?? this.ratingAvg,
        totalReviews: totalReviews ?? this.totalReviews,
        totalJobs: totalJobs ?? this.totalJobs,
      );
}
