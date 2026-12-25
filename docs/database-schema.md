# AbbotFix Firestore schema

Cloud Firestore: Collection -> Document -> Fields.
Photos live in Firebase Storage; Firestore stores only URLs.

- `users/{uid}`: name, phone, role (user/provider/admin), photoUrl,
  fcmToken, isBlocked, createdAt. Document ID = Firebase Auth UID.
- `providers/{uid}`: same UID as users. serviceId, description,
  experienceYears, priceList [{name, price}], cnic, cnicPhotoUrl,
  shopName, shopAddress, shopLocation, shopPhotoUrl, openingTime,
  closingTime, area, photoUrl, workPhotoUrls, approvalStatus
  (pending/approved/rejected), availabilityOn, availableUntil,
  lastSeen (heartbeat), location, hasPendingRequest, isOnJob,
  isBlocked, ratingAvg, totalReviews, totalJobs.
- `services/{serviceId}`: name, description, iconName, isActive.
  Managed by Admin.
- `bookings/{bookingId}`: userId, providerId, serviceId, userName,
  providerName, address, location, distanceKm, visitingCharges
  (locked at request), problem, problemPhotoUrl, status
  (pending/accepted/onTheWay/arrived/completed/rejected/expired/
  cancelled), requestExpiresAt (created + 3 minutes),
  estimatedArrivalMinutes, providerLocation,
  providerLocationUpdatedAt, amountPaid, createdAt, completedAt.
- `reviews/{reviewId}`: bookingId, userId, providerId, userName,
  rating, comment, createdAt. One per completed booking.
- `chats/{userId_providerId}`: participants, lastMessage,
  lastMessageAt; sub-collection `messages`: senderId, text,
  imageUrl, isRead, createdAt.
- `complaints/{complaintId}`: userId, providerId, bookingId,
  userName, providerName, reason, description, status
  (open/resolved), adminReply, createdAt.
- `notifications/{notificationId}`: userId, title, body, type,
  relatedId, isRead, createdAt.

Relationships: one user -> one provider profile (same UID);
one service -> many providers; user + provider -> many bookings;
one booking -> one review and maybe one complaint;
one chat -> many messages.
