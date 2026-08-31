import Flutter
import UIKit
import FirebaseCore
import FirebaseMessaging

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // ── 1. Firebase Native SDK Başlat ──
    FirebaseApp.configure()

    // ── 2. Flutter Plugin Kaydı ──
    GeneratedPluginRegistrant.register(with: self)

    // ── 3. APNs Kaydı Başlat ──
    application.registerForRemoteNotifications()

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // ── APNs Token Callback ──
  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    // Firebase Messaging'e APNs token'ı ilet
    Messaging.messaging().apnsToken = deviceToken
    debugPrint("✅ [NATIVE APNs SUCCESS] Token alındı: \(deviceToken)")

    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
  }

  // ── APNs Kayıt Hatası ──
  override func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    debugPrint("❌ [NATIVE APNs ERROR] Apple token vermeyi reddetti: \(error.localizedDescription)")
    super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
  }
}
