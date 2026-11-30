import Flutter
import UIKit
import UserNotifications

// UIScene lifecycle (required from iOS 27): the window comes from a scene,
// so plugins are registered once Flutter's implicit engine is ready rather
// than at launch. Matches Flutter's current iOS app template.
@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Check-in reminders (flutter_local_notifications): with the app as the
    // notification delegate, a reminder that fires while Between is open is
    // still shown instead of being dropped silently.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
