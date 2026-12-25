import 'package:connectivity_plus/connectivity_plus.dart';

/// Device internet/network check for the signed-in provider.
///
/// Online/Available both require internet: switch ON + internet +
/// in the app = Online; switch ON + internet + not in the app =
/// Available; no internet = Offline (unreachable).
///
/// Note: connectivity_plus reports a network connection (Wi-Fi /
/// mobile data / ethernet). A connected network with no real
/// internet behind it can still slip through — in real mode the
/// 3-minute request expiry covers that case.
class ConnectivityService {
  ConnectivityService._();
  static final ConnectivityService instance = ConnectivityService._();

  final Connectivity _connectivity = Connectivity();

  static bool _hasNetwork(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  /// True when the device currently has a network connection.
  /// If the check itself fails, assume internet so a plugin error
  /// does not falsely mark the provider Offline.
  Future<bool> hasInternet() async {
    try {
      return _hasNetwork(await _connectivity.checkConnectivity());
    } catch (_) {
      return true;
    }
  }

  /// Emits whenever connectivity changes while the app is open.
  Stream<bool> get changes =>
      _connectivity.onConnectivityChanged.map(_hasNetwork);
}
