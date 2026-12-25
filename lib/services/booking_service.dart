import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/booking.dart';
import 'firebase_bootstrap.dart';

/// Booking request lifecycle, including the 3-minute accept window.
///
/// Rules enforced here (locked flow):
/// - One active request per user, one pending request per provider.
/// - Pending request locks the provider as Busy for other users.
/// - No answer in 3 minutes = expired (auto-reject).
/// - User can cancel while waiting.
/// - Exact location/phone unlock only after acceptance (UI + rules).
class BookingService {
  BookingService._();
  static final BookingService instance = BookingService._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Creates a pending request and locks the provider as Busy.
  /// Throws a readable message if either side already has an active job.
  Future<String> sendRequest(Booking booking) async {
    if (!FirebaseBootstrap.isReady) return booking.id;

    // One active request per user.
    final userActive = await _db
        .collection('bookings')
        .where('userId', isEqualTo: booking.userId)
        .where(
          'status',
          whereIn: ['pending', 'accepted', 'onTheWay', 'arrived'],
        )
        .limit(1)
        .get();
    if (userActive.docs.isNotEmpty) {
      throw Exception('You already have an active booking.');
    }

    final providerRef = _db.collection('providers').doc(booking.providerId);
    final bookingRef = _db.collection('bookings').doc();

    await _db.runTransaction((tx) async {
      final providerDoc = await tx.get(providerRef);
      final data = providerDoc.data() ?? <String, dynamic>{};
      if (data['hasPendingRequest'] == true || data['isOnJob'] == true) {
        throw Exception('This provider just became busy. Try another one.');
      }
      tx.set(bookingRef, booking.toMap());
      tx.update(providerRef, {'hasPendingRequest': true});
    });
    return bookingRef.id;
  }

  Stream<Booking?> watchBooking(String bookingId) {
    return _db
        .collection('bookings')
        .doc(bookingId)
        .snapshots()
        .map((doc) => doc.exists ? Booking.fromMap(doc.id, doc.data()!) : null);
  }

  Stream<List<Booking>> watchUserBookings(String userId) {
    return _db
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => Booking.fromMap(d.id, d.data())).toList(),
        );
  }

  Stream<List<Booking>> watchProviderBookings(String providerId) {
    return _db
        .collection('bookings')
        .where('providerId', isEqualTo: providerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => Booking.fromMap(d.id, d.data())).toList(),
        );
  }

  Stream<List<Booking>> watchAllBookings() {
    return _db
        .collection('bookings')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => Booking.fromMap(d.id, d.data())).toList(),
        );
  }

  /// Provider accepts and confirms ETA (15/20/30 minutes).
  /// Fails if the 3 minutes already ran out.
  Future<void> accept(String bookingId, int etaMinutes) async {
    if (!FirebaseBootstrap.isReady) return;
    final ref = _db.collection('bookings').doc(bookingId);
    await _db.runTransaction((tx) async {
      final doc = await tx.get(ref);
      final booking = Booking.fromMap(doc.id, doc.data()!);
      if (booking.isExpired) {
        throw Exception('This request has expired.');
      }
      tx.update(ref, {
        'status': BookingStatus.accepted.value,
        'estimatedArrivalMinutes': etaMinutes,
      });
      tx.update(_db.collection('providers').doc(booking.providerId), {
        'hasPendingRequest': false,
        'isOnJob': true,
      });
    });
  }

  Future<void> reject(String bookingId) =>
      _closePending(bookingId, BookingStatus.rejected);

  Future<void> cancelByUser(String bookingId) =>
      _closePending(bookingId, BookingStatus.cancelled);

  /// Called by the waiting/incoming screens when the countdown hits 0.
  Future<void> expire(String bookingId) =>
      _closePending(bookingId, BookingStatus.expired);

  Future<void> _closePending(String bookingId, BookingStatus status) async {
    if (!FirebaseBootstrap.isReady) return;
    final ref = _db.collection('bookings').doc(bookingId);
    await _db.runTransaction((tx) async {
      final doc = await tx.get(ref);
      if (!doc.exists) return;
      final booking = Booking.fromMap(doc.id, doc.data()!);
      if (!booking.isPending) return; // already answered
      tx.update(ref, {'status': status.value});
      tx.update(_db.collection('providers').doc(booking.providerId), {
        'hasPendingRequest': false,
      });
    });
  }

  Future<void> startJourney(String bookingId) async {
    if (!FirebaseBootstrap.isReady) return;
    await _db.collection('bookings').doc(bookingId).update({
      'status': BookingStatus.onTheWay.value,
    });
  }

  /// Live tracking: provider phone writes its position here about
  /// every 10 metres; the customer's tracking screen listens.
  Future<void> updateProviderLocation(
    String bookingId,
    double lat,
    double lng,
  ) async {
    if (!FirebaseBootstrap.isReady) return;
    await _db.collection('bookings').doc(bookingId).update({
      'providerLocation': GeoPoint(lat, lng),
      'providerLocationUpdatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markArrived(String bookingId) async {
    if (!FirebaseBootstrap.isReady) return;
    await _db.collection('bookings').doc(bookingId).update({
      'status': BookingStatus.arrived.value,
    });
  }

  /// Completing a job REQUIRES the amount received - it feeds the
  /// provider's revenue record and monthly sales chart.
  Future<void> complete(String bookingId, int amountReceived) async {
    if (amountReceived <= 0) {
      throw Exception('Enter the amount received to complete the job.');
    }
    if (!FirebaseBootstrap.isReady) return;
    final ref = _db.collection('bookings').doc(bookingId);
    await _db.runTransaction((tx) async {
      final doc = await tx.get(ref);
      final booking = Booking.fromMap(doc.id, doc.data()!);
      tx.update(ref, {
        'status': BookingStatus.completed.value,
        'amountPaid': amountReceived,
        'completedAt': FieldValue.serverTimestamp(),
      });
      final providerRef = _db.collection('providers').doc(booking.providerId);
      final providerDoc = await tx.get(providerRef);
      final jobs = (providerDoc.data()?['totalJobs'] as num?)?.toInt() ?? 0;
      tx.update(providerRef, {'isOnJob': false, 'totalJobs': jobs + 1});
    });
  }
}
