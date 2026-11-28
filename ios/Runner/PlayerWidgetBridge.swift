import CryptoKit
import Flutter
import UIKit
import WidgetKit
#if canImport(ActivityKit)
import ActivityKit
#endif

/// The app's side of the player widgets (`lib/player_widgets.dart`): stores
/// the state and cover in the App Group, reloads the widgets, keeps the
/// sleep-timer Live Activity in step and hands queued taps to Dart.
final class PlayerWidgetBridge: NSObject {
  static let shared = PlayerWidgetBridge()
  private var channel: FlutterMethodChannel?
  private var observing = false

  static func install(on messenger: FlutterBinaryMessenger) {
    shared.attach(messenger)
  }

  private func attach(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "studio.sonvella/player-widgets", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
    self.channel = channel
    observe()
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any]
    switch call.method {
    case "update":
      guard let json = arguments?["state"] as? String else {
        result(nil)
        return
      }
      PlayerWidgetStore.writeState(json)
      WidgetCenter.shared.reloadTimelines(ofKind: PlayerWidgetStore.kind)
      updateLiveActivity()
      result(nil)
    case "cover":
      result(
        writeCover(
          key: arguments?["key"] as? String,
          bytes: arguments?["bytes"] as? FlutterStandardTypedData))
    case "take":
      result(PlayerWidgetStore.take())
    case "canPin", "pin":
      // iOS has no in-app way to place a widget, so Settings hides the row.
      result(false)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Taps queued by the intents (in this process or another) wake Dart.
  private func observe() {
    guard !observing else { return }
    observing = true
    CFNotificationCenterAddObserver(
      CFNotificationCenterGetDarwinNotifyCenter(),
      nil,
      { _, _, _, _, _ in
        DispatchQueue.main.async {
          PlayerWidgetBridge.shared.channel?.invokeMethod("wake", arguments: nil)
        }
      },
      PlayerWidgetStore.actionNotification as CFString,
      nil,
      .deliverImmediately)
  }

  private func writeCover(key: String?, bytes: FlutterStandardTypedData?) -> String? {
    guard let key, let bytes, let folder = PlayerWidgetStore.folder else { return nil }
    let digest = Insecure.SHA1.hash(data: Data(key.utf8))
    let name = "cover-" + digest.prefix(6).map { String(format: "%02x", $0) }.joined() + ".png"
    let manager = FileManager.default
    do {
      try manager.createDirectory(at: folder, withIntermediateDirectories: true)
      for file in (try? manager.contentsOfDirectory(atPath: folder.path)) ?? [] where file != name {
        try? manager.removeItem(at: folder.appendingPathComponent(file))
      }
      let url = folder.appendingPathComponent(name)
      try bytes.data.write(to: url, options: .atomic)
      return url.path
    } catch {
      NSLog("Sonvella widget cover failed: \(error)")
      return nil
    }
  }

  /// Shows the sleep timer on the lock screen and in the Dynamic Island
  /// while it runs and sound plays; ends it otherwise.
  private func updateLiveActivity() {
    #if canImport(ActivityKit)
    guard #available(iOS 16.2, *) else { return }
    let state = PlayerWidgetStore.readState()
    let activities = Activity<SleepTimerAttributes>.activities
    guard state.playing, let timer = state.timer() else {
      for activity in activities {
        Task { await activity.end(nil, dismissalPolicy: .immediate) }
      }
      return
    }
    let content = ActivityContent(
      state: SleepTimerAttributes.ContentState(
        title: state.title, detail: state.detail, start: timer.lowerBound,
        end: timer.upperBound, cover: state.cover),
      staleDate: timer.upperBound)
    if let current = activities.first {
      if current.content.state != content.state {
        Task { await current.update(content) }
      }
    } else if ActivityAuthorizationInfo().areActivitiesEnabled {
      // Starting needs the app in the foreground; a timer set from a widget
      // while the app is in the background just skips the activity.
      _ = try? Activity.request(attributes: SleepTimerAttributes(), content: content, pushType: nil)
    }
    #endif
  }
}
