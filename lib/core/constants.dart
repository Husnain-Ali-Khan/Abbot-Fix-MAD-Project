/// App-wide constants for AbbotFix.
///
/// Anything that is a *rule of the system* (locked flow, 24 Dec 2026)
/// lives here so the whole team uses the same numbers.
class AppConstants {
  AppConstants._();

  static const String appName = 'AbbotFix';
  static const String city = 'Abbottabad';

  /// How long a provider gets to accept/reject a request.
  static const Duration requestWindow = Duration(minutes: 3);

  /// Visiting charges: minimum Rs. 300, then Rs. 100 per 500 m.
  static const int minVisitingCharges = 300;
  static const int chargesPer500m = 100;

  /// Provider presence heartbeat: app writes `lastSeen` this often,
  /// and a provider is treated as offline after [offlineAfter].
  static const Duration heartbeatInterval = Duration(seconds: 30);
  static const Duration offlineAfter = Duration(minutes: 1);

  /// Availability auto-expires if the provider forgets to switch off.
  static const Duration availabilityDuration = Duration(hours: 4);

  /// Set to true ONLY after a real Google Maps API key has been added
  /// to AndroidManifest.xml / iOS AppDelegate. Until then the app shows
  /// a map placeholder instead of a grey/broken map.
  /// Never commit a real API key to GitHub.
  static const bool googleMapsConfigured = false;

  /// Abbottabad centre (approx.) - used as the default map position and
  /// as the demo user location until real GPS is available.
  static const double abbottabadLat = 34.1558;
  static const double abbottabadLng = 73.2194;

  /// Phone numbers (in +92 format, e.g. '+923001234567') that are
  /// routed to the Admin panel after OTP login, even before a
  /// Firestore user document exists.
  ///
  /// This list is EMPTY by default and contains no secret: add the
  /// owner's own admin number here, or (preferred for live use) set
  /// `users/{uid}.role` to 'admin' in the Firestore console after the
  /// admin's first OTP login. The app checks both. See FIXES-v3.md.
  static const List<String> adminPhones = <String>[];
}

/// The three roles in the one role-based app.
enum UserRole { user, provider, admin }

extension UserRoleX on UserRole {
  String get value => name; // stored in Firestore as "user"/"provider"/"admin"

  static UserRole fromValue(String? v) => UserRole.values.firstWhere(
        (r) => r.name == v,
        orElse: () => UserRole.user,
      );
}

/// Combined badge shown to customers (priority Busy > Online >
/// Available > Offline):
/// Online = availability switch ON + device has internet + provider
/// is currently in the app (fresh heartbeat).
/// Available = switch ON + device has internet, but provider is NOT
/// currently in the app. He can still receive requests (push
/// notification in real mode).
/// Busy = on a job / a request is waiting for his reply.
/// Offline = switch OFF/expired, no internet, or not approved/blocked.
enum ProviderBadge { online, available, busy, offline }

extension ProviderBadgeX on ProviderBadge {
  String get label => switch (this) {
        ProviderBadge.online => 'Online',
        ProviderBadge.available => 'Available',
        ProviderBadge.busy => 'Busy',
        ProviderBadge.offline => 'Offline',
      };
}

/// Booking lifecycle:
/// pending -> accepted -> onTheWay -> arrived -> completed
/// pending -> rejected / expired / cancelled
enum BookingStatus {
  pending,
  accepted,
  onTheWay,
  arrived,
  completed,
  rejected,
  expired,
  cancelled,
}

extension BookingStatusX on BookingStatus {
  String get value => name;

  String get label => switch (this) {
        BookingStatus.pending => 'Waiting for provider',
        BookingStatus.accepted => 'Accepted',
        BookingStatus.onTheWay => 'On the way',
        BookingStatus.arrived => 'Arrived',
        BookingStatus.completed => 'Completed',
        BookingStatus.rejected => 'Rejected',
        BookingStatus.expired => 'No response (expired)',
        BookingStatus.cancelled => 'Cancelled',
      };

  static BookingStatus fromValue(String? v) => BookingStatus.values.firstWhere(
        (s) => s.name == v,
        orElse: () => BookingStatus.pending,
      );
}
