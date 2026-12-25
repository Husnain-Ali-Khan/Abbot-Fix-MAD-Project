import 'package:abbotfix/core/constants.dart';
import 'package:abbotfix/core/fuzzy_search.dart';
import 'package:abbotfix/core/utils.dart';
import 'package:abbotfix/models/provider_profile.dart';
import 'package:abbotfix/models/service_category.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Visiting charges formula (min Rs.300 + Rs.100/500m)', () {
    test('short distance pays the minimum', () {
      expect(visitingCharges(0.3), 300);
      expect(visitingCharges(1.2), 300);
    });

    test('longer distance rounds up per 500 metres', () {
      expect(visitingCharges(2.3), 500);
      expect(visitingCharges(5), 1000);
    });
  });

  group('Phone normalisation', () {
    test('local format becomes +92 format', () {
      expect(normalizePkPhone('03001234567'), '+923001234567');
      expect(isValidPkPhone('03001234567'), isTrue);
      expect(isValidPkPhone('12345'), isFalse);
    });
  });

  group('Provider badge (Online / Available / Busy / Offline)', () {
    ProviderProfile make({
      bool switchOn = true,
      bool inApp = true,
      bool internet = true,
      bool onJob = false,
      bool pending = false,
    }) {
      final now = DateTime.now();
      return ProviderProfile(
        uid: 'p1',
        name: 'Test Barber',
        phone: '+923001234567',
        serviceId: 'barber',
        approvalStatus: ApprovalStatus.approved,
        availabilityOn: switchOn,
        availableUntil: now.add(const Duration(hours: 2)),
        lastSeen: inApp ? now : now.subtract(const Duration(minutes: 10)),
        hasInternet: internet,
        isOnJob: onJob,
        hasPendingRequest: pending,
      );
    }

    test('switch ON + internet + in app = Online, can receive', () {
      final p = make();
      expect(p.badge, ProviderBadge.online);
      expect(p.canReceiveRequest, isTrue);
    });

    test('switch ON + internet + not in app = Available, can receive', () {
      final p = make(inApp: false);
      expect(p.badge, ProviderBadge.available);
      expect(p.canReceiveRequest, isTrue);
    });

    test('switch OFF = Offline, cannot receive', () {
      final p = make(switchOn: false);
      expect(p.badge, ProviderBadge.offline);
      expect(p.canReceiveRequest, isFalse);
    });

    test('no internet = Offline even in the app', () {
      expect(make(internet: false).badge, ProviderBadge.offline);
      expect(
        make(internet: false, inApp: false).badge,
        ProviderBadge.offline,
      );
      expect(make(internet: false).canReceiveRequest, isFalse);
    });

    test('Busy overrides Online (job or pending request)', () {
      expect(make(onJob: true).badge, ProviderBadge.busy);
      expect(make(pending: true).badge, ProviderBadge.busy);
      expect(make(onJob: true).canReceiveRequest, isFalse);
    });

    test('hasInternet survives toMap/fromMap, defaults true', () {
      final restored =
          ProviderProfile.fromMap('p1', make(internet: false).toMap());
      expect(restored.hasInternet, isFalse);
      final oldData = make().toMap()..remove('hasInternet');
      expect(ProviderProfile.fromMap('p1', oldData).hasInternet, isTrue);
    });
  });

  group('Fuzzy / typo-tolerant search', () {
    const services = [
      ServiceCategory(id: 'barber', name: 'Barber'),
      ServiceCategory(id: 'plumber', name: 'Plumber'),
      ServiceCategory(id: 'electrician', name: 'Electrician'),
      ServiceCategory(id: 'cleaner', name: 'Home Cleaning'),
    ];

    test('misspelled queries still find the service', () {
      expect(searchServices('barbr', services).first.service.id, 'barber');
      expect(searchServices('plumbr', services).first.service.id, 'plumber');
      expect(
        searchServices('electrition', services).first.service.id,
        'electrician',
      );
      expect(searchServices('clening', services).first.service.id, 'cleaner');
    });

    test('unrelated query finds nothing', () {
      expect(searchServices('zzzzqq', services), isEmpty);
    });

    test('levenshtein distance is correct', () {
      expect(levenshtein('barber', 'barbr'), 1);
      expect(levenshtein('', 'abc'), 3);
    });
  });
}
