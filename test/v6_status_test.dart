import 'package:abbotfix/core/constants.dart';
import 'package:abbotfix/services/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v6: Online / Available / Busy / Offline status system.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('demo barbers show all four statuses, sorted in that order', () {
    final state = AppState();
    final barbers = state.providersForService(
      'barber',
      sortByDistance: false,
    );
    expect(
      barbers.map((p) => p.badge).toList(),
      [
        ProviderBadge.online, // Ahmed: switch ON, internet, in app
        ProviderBadge.available, // Bilal: switch ON, internet, not in app
        ProviderBadge.busy, // Usman: on a job
        ProviderBadge.offline, // Imran: switch OFF
      ],
    );
    // Online and Available can both be requested.
    expect(barbers[0].canReceiveRequest, isTrue);
    expect(barbers[1].canReceiveRequest, isTrue);
    expect(barbers[2].canReceiveRequest, isFalse);
    expect(barbers[3].canReceiveRequest, isFalse);
  });

  test('own provider: internet loss makes Offline, back makes Online', () {
    final state = AppState();
    state.switchToProvider(state.providerById('demo-barber-1')!);
    state.setMyAvailability(true, hasInternet: true);
    expect(state.myProviderProfile.badge, ProviderBadge.online);

    state.heartbeatTick(hasInternet: false);
    expect(state.myProviderProfile.badge, ProviderBadge.offline);

    state.heartbeatTick(hasInternet: true);
    expect(state.myProviderProfile.badge, ProviderBadge.online);

    state.setMyAvailability(false, hasInternet: true);
    expect(state.myProviderProfile.badge, ProviderBadge.offline);
  });
}
