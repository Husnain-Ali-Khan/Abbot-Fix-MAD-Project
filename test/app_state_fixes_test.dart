import 'package:abbotfix/core/constants.dart';
import 'package:abbotfix/models/provider_profile.dart';
import 'package:abbotfix/models/review.dart';
import 'package:abbotfix/services/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regression tests for the three-mode test report fixes (v3).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AppState customerState() {
    final state = AppState();
    state.setSession(
      name: 'Ali Khan',
      phoneNumber: '+923001234567',
      userRole: UserRole.user,
      uid: 'demo-user',
    );
    return state;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Waiting screen cancel (issue 1)', () {
    test('cancelling a pending request frees the provider', () {
      final state = customerState();
      final ahmed = state.providerById('demo-barber-1')!;
      expect(ahmed.badge, ProviderBadge.available);

      final booking = state.createRequest(
        provider: ahmed,
        address: 'Mandian, Abbottabad',
        problem: 'Haircut',
      );
      expect(state.providerById('demo-barber-1')!.badge, ProviderBadge.busy);
      expect(state.pendingRequestFor('demo-barber-1')?.id, booking.id);

      // What pressing back on the Waiting screen now does.
      state.cancelRequest(booking.id);

      expect(state.bookingById(booking.id)!.status, BookingStatus.cancelled);
      expect(
        state.providerById('demo-barber-1')!.badge,
        ProviderBadge.available,
      );
      expect(state.pendingRequestFor('demo-barber-1'), isNull);

      // And he can be requested again.
      final again = state.createRequest(
        provider: state.providerById('demo-barber-1')!,
        address: 'Mandian, Abbottabad',
        problem: 'Beard',
      );
      expect(again.status, BookingStatus.pending);
    });

    test('cancel does nothing once the provider accepted', () {
      final state = customerState();
      final booking = state.createRequest(
        provider: state.providerById('demo-barber-1')!,
        address: 'Mandian',
        problem: 'Haircut',
      );
      state.acceptBooking(booking.id, 20);
      state.cancelRequest(booking.id);
      expect(state.bookingById(booking.id)!.status, BookingStatus.accepted);
    });
  });

  group('My Bookings filtering (issue 3)', () {
    test('only the signed-in customer bookings are returned', () {
      final state = customerState();
      // Seed data has Sara's booking (demo-user-7) and Ali's (demo-user).
      expect(state.bookings.length, greaterThan(state.myBookings.length));
      expect(state.myBookings.every((b) => b.userId == 'demo-user'), isTrue);
      expect(
        state.myBookings.any((b) => b.userName == 'Sara'),
        isFalse,
      );
    });
  });

  group('Per-booking chat (issues 4 and 12)', () {
    test('messages never leak into another booking chat', () {
      final state = customerState();
      final first = state.createRequest(
        provider: state.providerById('demo-barber-1')!,
        address: 'Mandian',
        problem: 'Haircut',
      );
      state.acceptBooking(first.id, 15);
      state.completeBooking(first.id, 1500);
      final second = state.createRequest(
        provider: state.providerById('demo-barber-1')!,
        address: 'Mandian',
        problem: 'Beard',
      );

      state.sendChatMessage(first.id, 'First job message');
      state.sendChatMessage(second.id, 'Second job message');

      expect(
        state.messagesForBooking(first.id).map((m) => m.text),
        ['First job message'],
      );
      expect(
        state.messagesForBooking(second.id).map((m) => m.text),
        ['Second job message'],
      );
      expect(
        state.messagesForBooking(first.id).single.senderId,
        'demo-user',
      );
      expect(
        state.messagesForBooking(first.id).single.bookingId,
        first.id,
      );
    });
  });

  group('Provider registration (issues 6 and 10)', () {
    test('registration saves profile, reaches admin queue, is mine', () {
      final state = AppState();
      state.setSession(
        name: 'Husnain Ali',
        phoneNumber: '+923009999999',
        userRole: UserRole.provider,
        uid: 'provider-husnain',
      );
      final saved = state.registerProvider(
        const ProviderProfile(
          uid: 'provider-husnain',
          name: 'Husnain Ali',
          phone: '+923009999999',
          serviceId: 'electrician',
          description: 'UPS and wiring expert',
          experienceYears: 4,
          priceList: [PriceItem(name: 'Fan repair', price: 800)],
          cnic: '13503-1234567-1',
          area: 'Mandian',
          approvalStatus: ApprovalStatus.pending,
        ),
      );

      expect(saved.approvalStatus, ApprovalStatus.pending);
      expect(
        state.pendingProviders.map((p) => p.uid),
        contains('provider-husnain'),
      );
      // Dashboard identity is the registered provider, not Ahmed Khan.
      expect(state.myProviderProfile.name, 'Husnain Ali');
      expect(state.myProviderProfile.serviceId, 'electrician');

      // Admin approval makes him appear in customer search lists.
      state.setApproval('provider-husnain', ApprovalStatus.approved);
      expect(
        state.providersForService('electrician').map((p) => p.uid),
        contains('provider-husnain'),
      );
    });
  });

  group('Accept / reject / complete sync (issues 7 and 8)', () {
    test('customer request reaches provider; accept syncs back', () {
      final state = customerState();
      final booking = state.createRequest(
        provider: state.providerById('demo-barber-1')!,
        address: 'Mandian',
        problem: 'Haircut',
      );
      // Provider side sees the real booking (no simulate needed).
      expect(state.pendingRequestFor('demo-barber-1')?.id, booking.id);

      state.switchToProvider(state.providerById('demo-barber-1')!);
      state.acceptBooking(booking.id, 20);
      expect(state.activeJobFor('demo-barber-1')?.id, booking.id);

      state.switchToCustomer();
      final seenByCustomer = state.myBookings.firstWhere(
        (b) => b.id == booking.id,
      );
      expect(seenByCustomer.status, BookingStatus.accepted);
      expect(seenByCustomer.estimatedArrivalMinutes, 20);
    });

    test('reject frees the provider and shows for the customer', () {
      final state = customerState();
      final booking = state.createRequest(
        provider: state.providerById('demo-barber-1')!,
        address: 'Mandian',
        problem: 'Haircut',
      );
      state.rejectBooking(booking.id);
      expect(state.bookingById(booking.id)!.status, BookingStatus.rejected);
      expect(
        state.providerById('demo-barber-1')!.badge,
        ProviderBadge.available,
      );
    });

    test('complete updates booking, earnings and admin revenue', () {
      final state = customerState();
      final ahmedJobsBefore = state.providerById('demo-barber-1')!.totalJobs;
      // Seed completed: Ahmed Rs.1,500 + Asif Rs.3,500.
      expect(state.providerEarnings('demo-barber-1'), 1500);
      expect(state.adminTotalRevenue, 5000);

      final booking = state.createRequest(
        provider: state.providerById('demo-barber-1')!,
        address: 'Mandian',
        problem: 'Haircut',
      );
      state.acceptBooking(booking.id, 15);
      state.startJourney(booking.id);
      state.markArrived(booking.id);
      state.completeBooking(booking.id, 2000);

      final done = state.bookingById(booking.id)!;
      expect(done.status, BookingStatus.completed);
      expect(done.amountPaid, 2000);
      expect(state.providerEarnings('demo-barber-1'), 3500);
      expect(state.adminTotalRevenue, 7000);
      expect(
        state.providerById('demo-barber-1')!.totalJobs,
        ahmedJobsBefore + 1,
      );
      expect(
        state.providerById('demo-barber-1')!.badge,
        ProviderBadge.available,
      );
      // Current month bucket contains the new amount (seed amounts
      // may fall in the previous month near a month boundary).
      expect(
          state.earningsThisMonth('demo-barber-1'), greaterThanOrEqualTo(2000));
      expect(state.monthlyRevenue().last.revenue, greaterThanOrEqualTo(2000));
      expect(state.monthlyRevenue().length, 6);
    });
  });

  group('Review from My Bookings (issue 5)', () {
    test('completed booking can be reviewed once', () {
      final state = customerState();
      final completed = state.myBookings.firstWhere(
        (b) => b.status == BookingStatus.completed,
      );
      expect(state.hasReviewForBooking(completed.id), isFalse);
      state.addReview(
        Review(
          id: 'review-test',
          bookingId: completed.id,
          userId: completed.userId,
          providerId: completed.providerId,
          userName: 'Ali Khan',
          rating: 5,
          comment: 'Great',
          createdAt: DateTime.now(),
        ),
      );
      expect(state.hasReviewForBooking(completed.id), isTrue);
      // Duplicate review is ignored.
      state.addReview(
        Review(
          id: 'review-test-2',
          bookingId: completed.id,
          userId: completed.userId,
          providerId: completed.providerId,
          userName: 'Ali Khan',
          rating: 1,
          createdAt: DateTime.now(),
        ),
      );
      expect(
        state.reviews.where((r) => r.bookingId == completed.id).length,
        1,
      );
    });
  });

  group('Session persistence and role switch (issues 2 and 12)', () {
    test('session and bookings survive a restart (restore)', () async {
      final state = customerState();
      final booking = state.createRequest(
        provider: state.providerById('demo-barber-1')!,
        address: 'Mandian',
        problem: 'Haircut',
      );
      state.sendChatMessage(booking.id, 'Assalam-o-Alaikum');
      await state.persistNow();

      final restarted = AppState();
      await restarted.restore();

      expect(restarted.isLoggedIn, isTrue);
      expect(restarted.userId, 'demo-user');
      expect(restarted.userName, 'Ali Khan');
      expect(restarted.role, UserRole.user);
      expect(restarted.bookingById(booking.id), isNotNull);
      expect(
        restarted.messagesForBooking(booking.id).single.text,
        'Assalam-o-Alaikum',
      );
    });

    test('registered provider and admin session restore', () async {
      final state = AppState();
      state.setSession(
        name: 'Husnain Ali',
        phoneNumber: '+923009999999',
        userRole: UserRole.provider,
        uid: 'provider-husnain',
      );
      state.registerProvider(
        const ProviderProfile(
          uid: 'provider-husnain',
          name: 'Husnain Ali',
          phone: '+923009999999',
          serviceId: 'plumber',
          cnic: '13503-1234567-1',
          approvalStatus: ApprovalStatus.pending,
        ),
      );
      await state.persistNow();

      final restarted = AppState();
      await restarted.restore();
      expect(restarted.role, UserRole.provider);
      expect(restarted.myProviderProfile.name, 'Husnain Ali');
      expect(
        restarted.pendingProviders.map((p) => p.uid),
        contains('provider-husnain'),
      );
    });

    test('role switch customer -> provider -> admin -> customer', () {
      final state = customerState();
      final booking = state.createRequest(
        provider: state.providerById('demo-barber-1')!,
        address: 'Mandian',
        problem: 'Haircut',
      );

      state.switchToProvider(state.providerById('demo-barber-1')!);
      expect(state.role, UserRole.provider);
      expect(state.myProviderProfile.name, 'Ahmed Khan');
      expect(state.pendingRequestFor('demo-barber-1')?.id, booking.id);
      state.acceptBooking(booking.id, 20);
      state.completeBooking(booking.id, 1800);

      state.switchToAdmin();
      expect(state.role, UserRole.admin);
      expect(state.adminTotalRevenue, 6800);

      state.switchToCustomer();
      expect(state.role, UserRole.user);
      expect(state.userId, 'demo-user');
      expect(
        state.myBookings.firstWhere((b) => b.id == booking.id).status,
        BookingStatus.completed,
      );
    });

    test('logout clears the saved session', () async {
      final state = customerState();
      await state.persistNow();
      state.logout();
      await state.persistNow();

      final restarted = AppState();
      await restarted.restore();
      expect(restarted.isLoggedIn, isFalse);
      // Demo data itself is kept for the next login on this phone.
      expect(restarted.bookings, isNotEmpty);
    });
  });
}
