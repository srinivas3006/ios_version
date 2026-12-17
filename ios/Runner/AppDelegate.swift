import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    // Before the generated plugins: Flutter hands the launch options to scene
    // delegates in registration order and passes nil to the rest once one
    // claims them, so the launch link must be read first.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "DeepLinkBridge") {
      DeepLinkBridge.register(with: registrar)
    }
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "VideoWatermarkBridge") {
      VideoWatermarkBridge.register(with: registrar)
    }
  }
}

/// iOS side of DeepLinkService (Android: MainActivity.kt). The link that
/// launched the app goes to `getInitialLink` once; later ones are pushed
/// through `onDeepLink`. App links are handled here, and the Firebase Auth
/// reCAPTCHA callback still reaches its plugin.
final class DeepLinkBridge: NSObject, FlutterPlugin, FlutterSceneLifeCycleDelegate {
  private static let channelName = "com.vaaradhi.vaaradhi/deep_links"
  private static let webHosts: Set<String> = ["vaaradhinews.com", "www.vaaradhinews.com"]

  private let channel: FlutterMethodChannel
  private var initialLink: String?
  private var initialLinkConsumed = false

  init(channel: FlutterMethodChannel) {
    self.channel = channel
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: registrar.messenger())
    let instance = DeepLinkBridge(channel: channel)
    registrar.addMethodCallDelegate(instance, channel: channel)
    registrar.addSceneDelegate(instance)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "getInitialLink" else {
      result(FlutterMethodNotImplemented)
      return
    }
    result(initialLinkConsumed ? nil : initialLink)
    initialLinkConsumed = true
  }

  // Cold start. Returns false so Firebase still gets the options (a tapped
  // notification, the auth callback).
  @objc(scene:willConnectToSession:options:)
  func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions?
  ) -> Bool {
    guard let options = connectionOptions else { return false }
    let universal = options.userActivities
      .first { $0.activityType == NSUserActivityTypeBrowsingWeb }?.webpageURL
    let candidates = [universal].compactMap { $0 } + options.urlContexts.map { $0.url }
    if let url = candidates.first(where: DeepLinkBridge.isOurs) {
      initialLink = url.absoluteString
    }
    return false
  }

  // Custom scheme while running.
  @objc(scene:openURLContexts:)
  func scene(_ scene: UIScene, openURLContexts urlContexts: Set<UIOpenURLContext>) -> Bool {
    guard let url = urlContexts.map({ $0.url }).first(where: DeepLinkBridge.isOurs) else {
      return false
    }
    send(url)
    return true
  }

  // Universal Link while running.
  @objc(scene:continueUserActivity:)
  func scene(_ scene: UIScene, continue userActivity: NSUserActivity) -> Bool {
    guard userActivity.activityType == NSUserActivityTypeBrowsingWeb,
      let url = userActivity.webpageURL, DeepLinkBridge.isOurs(url)
    else { return false }
    send(url)
    return true
  }

  private func send(_ url: URL) {
    initialLinkConsumed = true
    channel.invokeMethod("onDeepLink", arguments: url.absoluteString)
  }

  static func isOurs(_ url: URL) -> Bool {
    switch url.scheme?.lowercased() {
    case "varadhi": return true
    case "vaaradhi":
      return url.host?.lowercased() == "advertise-with-us"
        && url.user == nil && url.password == nil && url.port == nil
        && url.path.allSatisfy { $0 == "/" }
    case "https": return webHosts.contains(url.host?.lowercased() ?? "")
    default: return false
    }
  }
}
