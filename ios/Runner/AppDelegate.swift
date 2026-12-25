import Flutter
import UIKit
// TODO (Google Maps): after adding your own Maps API key, uncomment:
// import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // TODO (Google Maps): replace with your own key, then set
    // AppConstants.googleMapsConfigured = true in Dart.
    // Never commit a real API key to a public GitHub repo.
    // GMSServices.provideAPIKey("YOUR_GOOGLE_MAPS_API_KEY_HERE")
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
