import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/app_user.dart';
import '../models/complaint.dart';
import '../models/provider_profile.dart';
import '../models/review.dart';
import '../models/service_category.dart';
import 'firebase_bootstrap.dart';

/// All Cloud Firestore reads/writes except bookings and chat
/// (those have their own services).
///
/// Every method first checks [FirebaseBootstrap.isReady]. In demo mode
/// the UI uses sample data from `demo_data.dart` instead.
class FirestoreService {
  FirestoreService._();
  static final FirestoreService instance = FirestoreService._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  // ---------------------------------------------------------------- users
  Future<void> saveUser(AppUser user) async {
    if (!FirebaseBootstrap.isReady) return;
    await _db
        .collection('users')
        .doc(user.uid)
        .set(user.toMap(), SetOptions(merge: true));
  }

  Future<AppUser?> getUser(String uid) async {
    if (!FirebaseBootstrap.isReady) return null;
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromMap(uid, doc.data()!);
  }

  Stream<List<AppUser>> watchUsers() {
    return _db.collection('users').snapshots().map(
          (snap) =>
              snap.docs.map((d) => AppUser.fromMap(d.id, d.data())).toList(),
        );
  }

  Future<void> setUserBlocked(String uid, bool blocked) async {
    if (!FirebaseBootstrap.isReady) return;
    await _db.collection('users').doc(uid).update({'isBlocked': blocked});
  }

  // ------------------------------------------------------------- services
  Stream<List<ServiceCategory>> watchServices({bool activeOnly = true}) {
    Query<Map<String, dynamic>> query = _db.collection('services');
    if (activeOnly) query = query.where('isActive', isEqualTo: true);
    return query.snapshots().map(
          (snap) => snap.docs
              .map((d) => ServiceCategory.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  Future<void> saveService(ServiceCategory service) async {
    if (!FirebaseBootstrap.isReady) return;
    await _db
        .collection('services')
        .doc(service.id)
        .set(service.toMap(), SetOptions(merge: true));
  }

  // ------------------------------------------------------------ providers
  /// Approved providers of one service. Distance sorting and the
  /// Available/Busy/Offline badge are calculated in the app because
  /// they depend on the user's location and heartbeat freshness.
  Stream<List<ProviderProfile>> watchProvidersByService(String serviceId) {
    return _db
        .collection('providers')
        .where('serviceId', isEqualTo: serviceId)
        .where('approvalStatus', isEqualTo: 'approved')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ProviderProfile.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  Stream<List<ProviderProfile>> watchAllProviders() {
    return _db.collection('providers').snapshots().map(
          (snap) => snap.docs
              .map((d) => ProviderProfile.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  Future<ProviderProfile?> getProvider(String uid) async {
    if (!FirebaseBootstrap.isReady) return null;
    final doc = await _db.collection('providers').doc(uid).get();
    if (!doc.exists) return null;
    return ProviderProfile.fromMap(uid, doc.data()!);
  }

  Future<void> saveProvider(ProviderProfile provider) async {
    if (!FirebaseBootstrap.isReady) return;
    await _db
        .collection('providers')
        .doc(provider.uid)
        .set(provider.toMap(), SetOptions(merge: true));
  }

  Future<void> setApproval(String uid, ApprovalStatus status) async {
    if (!FirebaseBootstrap.isReady) return;
    await _db.collection('providers').doc(uid).update({
      'approvalStatus': status.name,
    });
  }

  Future<void> setProviderBlocked(String uid, bool blocked) async {
    if (!FirebaseBootstrap.isReady) return;
    await _db.collection('providers').doc(uid).update({'isBlocked': blocked});
  }

  /// Availability switch ON also sets the 4-hour auto-expiry.
  Future<void> setAvailability(
    String uid,
    bool on, {
    bool? hasInternet,
  }) async {
    if (!FirebaseBootstrap.isReady) return;
    await _db.collection('providers').doc(uid).update({
      'availabilityOn': on,
      'availableUntil':
          on ? DateTime.now().add(const Duration(hours: 4)) : null,
      'lastSeen': FieldValue.serverTimestamp(),
      if (hasInternet != null) 'hasInternet': hasInternet,
    });
  }

  /// Presence heartbeat: called about every 30 seconds while the
  /// provider app is open. Fresh heartbeat + switch ON + internet =
  /// Online; stale heartbeat + switch ON + internet = Available.
  Future<void> heartbeat(
    String uid, {
    double? lat,
    double? lng,
    bool? hasInternet,
  }) async {
    if (!FirebaseBootstrap.isReady) return;
    await _db.collection('providers').doc(uid).update({
      'lastSeen': FieldValue.serverTimestamp(),
      if (lat != null && lng != null) 'location': GeoPoint(lat, lng),
      if (hasInternet != null) 'hasInternet': hasInternet,
    });
  }

  // -------------------------------------------------------------- reviews
  Stream<List<Review>> watchReviewsForProvider(String providerId) {
    return _db
        .collection('reviews')
        .where('providerId', isEqualTo: providerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => Review.fromMap(d.id, d.data())).toList(),
        );
  }

  /// Adds a review and updates the provider's stored average rating
  /// in one transaction, so the two never disagree.
  Future<void> addReview(Review review) async {
    if (!FirebaseBootstrap.isReady) return;
    final providerRef = _db.collection('providers').doc(review.providerId);
    final reviewRef = _db.collection('reviews').doc();
    await _db.runTransaction((tx) async {
      final providerDoc = await tx.get(providerRef);
      final data = providerDoc.data() ?? <String, dynamic>{};
      final oldAvg = (data['ratingAvg'] as num?)?.toDouble() ?? 0;
      final oldCount = (data['totalReviews'] as num?)?.toInt() ?? 0;
      final newCount = oldCount + 1;
      final newAvg = ((oldAvg * oldCount) + review.rating) / newCount;
      tx.set(reviewRef, review.toMap());
      tx.update(providerRef, {
        'ratingAvg': double.parse(newAvg.toStringAsFixed(2)),
        'totalReviews': newCount,
      });
    });
  }

  Future<void> deleteReview(String reviewId) async {
    if (!FirebaseBootstrap.isReady) return;
    await _db.collection('reviews').doc(reviewId).delete();
  }

  // ----------------------------------------------------------- complaints
  Stream<List<Complaint>> watchComplaints() {
    return _db
        .collection('complaints')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => Complaint.fromMap(d.id, d.data())).toList(),
        );
  }

  Future<void> addComplaint(Complaint complaint) async {
    if (!FirebaseBootstrap.isReady) return;
    await _db.collection('complaints').add(complaint.toMap());
  }

  Future<void> resolveComplaint(String id, String adminReply) async {
    if (!FirebaseBootstrap.isReady) return;
    await _db.collection('complaints').doc(id).update({
      'status': ComplaintStatus.resolved.name,
      'adminReply': adminReply,
    });
  }

  // -------------------------------------------------------------- storage
  /// Uploads a photo (profile, CNIC, shop, work, problem) to Firebase
  /// Storage and returns its download URL. Firestore stores only the URL.
  /// CNIC images go under `cnic/` which security rules restrict to Admin.
  Future<String?> uploadImage({
    required String folder,
    required String ownerUid,
    required File file,
  }) async {
    if (!FirebaseBootstrap.isReady) return null;
    final name = '${DateTime.now().millisecondsSinceEpoch}.jpg';
    final ref = FirebaseStorage.instance.ref('$folder/$ownerUid/$name');
    await ref.putFile(file);
    return ref.getDownloadURL();
  }
}
