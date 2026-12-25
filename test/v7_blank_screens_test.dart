import 'package:abbotfix/core/theme.dart';
import 'package:abbotfix/screens/provider/active_job_screen.dart';
import 'package:abbotfix/screens/provider/directions_screen.dart';
import 'package:abbotfix/screens/provider/incoming_request_screen.dart';
import 'package:abbotfix/screens/user/tracking_screen.dart';
import 'package:abbotfix/services/app_state.dart';
import 'package:abbotfix/widgets/map_placeholder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v7 regression tests for the Dec 25 phone report:
/// 1. Provider Reject button text was invisible (white on white).
/// 2. Provider Active Job screen was blank under the title.
/// 3. Customer Track Provider screen was a blank white page.
/// Root cause of 2+3: CenteredActionRow (Directions/Call/Chat)
/// was a stretch Row inside a Card/Column in a ListView, where
/// height is unbounded, so layout threw "BoxConstraints forces
/// an infinite height" and the whole body rendered blank.
/// MapPlaceholder also put its provider pin at top = infinity
/// for the same unbounded-height reason.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  AppState acceptedBookingState() {
    final state = AppState();
    final provider = state.providers.first;
    final booking = state.createRequest(
      provider: provider,
      address: 'Jinnahabad, Abbottabad',
      problem: 'Haircut at home',
      customerName: 'Test Customer',
      customerPhone: '+923001234567',
    );
    state.acceptBooking(booking.id, 20);
    return state;
  }

  String acceptedBookingId(AppState state) =>
      state.bookings.firstWhere((b) => b.userName == 'Test Customer').id;

  testWidgets('map placeholder with provider pin renders inside a ListView',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ListView(
            children: const [
              MapPlaceholder(
                centerLat: 34.1558,
                centerLng: 73.2194,
                providerLat: 34.1458,
                providerLng: 73.2094,
                height: 260,
                label: 'Customer location',
                providerLabel: 'You',
                showRoute: true,
              ),
              Text('Below the map'),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Map placeholder (demo mode)'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Below the map'), findsOneWidget);
    // Provider pin must sit inside the 260-high map, not at infinity.
    final pinCentre = tester.getCenter(find.byIcon(Icons.directions_bike));
    expect(pinCentre.dy, greaterThan(0));
    expect(pinCentre.dy, lessThan(260));
  });

  testWidgets('Active Job screen shows job content after accept',
      (tester) async {
    final state = acceptedBookingState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: ActiveJobScreen(bookingId: acceptedBookingId(state)),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Active Job'), findsOneWidget);
    expect(find.text('Test Customer'), findsOneWidget);
    expect(find.textContaining('Haircut at home'), findsOneWidget);
    expect(find.text('Directions'), findsOneWidget);
    expect(find.text('Call'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(
      find.text('Start Journey (share live location)'),
      findsOneWidget,
    );
  });

  testWidgets('Track Provider screen shows tracking content', (tester) async {
    final state = acceptedBookingState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: TrackingScreen(bookingId: acceptedBookingId(state)),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Track Provider'), findsOneWidget);
    expect(find.text('Your location'), findsOneWidget);
    expect(find.textContaining('ETA'), findsWidgets);
    expect(find.text('Call'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);

    // Dispose the demo movement timer.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('Reject button is white text on red, never white-on-white', () {
    final style = rejectRequestButtonStyle;
    expect(style.backgroundColor!.resolve({}), const Color(0xFFDC2626));
    expect(style.foregroundColor!.resolve({}), Colors.white);
    expect(
      style.foregroundColor!.resolve({}),
      isNot(style.backgroundColor!.resolve({})),
    );
    expect(
      style.foregroundColor!.resolve({WidgetState.disabled}),
      isNot(style.backgroundColor!.resolve({WidgetState.disabled})),
    );
  });

  testWidgets('Directions screen (same action row) is not blank either',
      (tester) async {
    final state = acceptedBookingState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: DirectionsScreen(bookingId: acceptedBookingId(state)),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Directions'), findsOneWidget);
    expect(find.text('Test Customer'), findsOneWidget);
    expect(find.text('Call'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
  });
}
