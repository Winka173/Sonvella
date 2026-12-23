import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

// Compiled into both Runner and the SonvellaWidgets extension. The app writes
// the state (`lib/player_widgets.dart` → `PlayerWidgetBridge.swift`), the
// widgets draw it and queue taps; no playback logic lives here.

enum PlayerWidgetStore {
  /// The registered App Group the Background Assets downloader also uses.
  static let group = "group.studio.sonvella.sonvella.content"
  static let kind = "SonvellaPlayer"
  static let stateKey = "widget.state"
  static let actionsKey = "widget.actions"
  /// Darwin notification posted after a tap is queued.
  static let actionNotification = "studio.sonvella.widget.action"
  static let maxPending = 8

  static var defaults: UserDefaults? { UserDefaults(suiteName: group) }

  static var folder: URL? {
    FileManager.default
      .containerURL(forSecurityApplicationGroupIdentifier: group)?
      .appendingPathComponent("widget", isDirectory: true)
  }

  static func readState() -> PlayerWidgetState {
    guard let raw = defaults?.string(forKey: stateKey),
          let data = raw.data(using: .utf8),
          let state = try? JSONDecoder().decode(PlayerWidgetState.self, from: data)
    else { return .empty }
    return state
  }

  static func writeState(_ json: String) {
    defaults?.set(json, forKey: stateKey)
  }

  /// Queues a widget tap for the app, which runs the queue in order.
  static func enqueue(_ action: String) {
    guard isValid(action), let defaults else { return }
    var queue = defaults.stringArray(forKey: actionsKey) ?? []
    if queue.count < maxPending { queue.append(action) }
    defaults.set(queue, forKey: actionsKey)
    CFNotificationCenterPostNotification(
      CFNotificationCenterGetDarwinNotifyCenter(),
      CFNotificationName(actionNotification as CFString),
      nil, nil, true)
  }

  /// Waits until the app has written a state other than [previous], so the
  /// reload WidgetKit runs when an intent returns draws the new state. A
  /// reload the app asks for from the background right after that one can be
  /// dropped, which left the play button stale on a device.
  static func awaitChange(from previous: String?, timeout: TimeInterval = 4) async {
    let deadline = Date().addingTimeInterval(timeout)
    while Date() < deadline {
      try? await Task.sleep(nanoseconds: 100_000_000)
      if defaults?.string(forKey: stateKey) != previous {
        // Let a second write in the same change (cover, timer) land too.
        try? await Task.sleep(nanoseconds: 150_000_000)
        return
      }
    }
  }

  static var rawState: String? { defaults?.string(forKey: stateKey) }

  static func take() -> [String] {
    guard let defaults else { return [] }
    let queue = defaults.stringArray(forKey: actionsKey) ?? []
    defaults.removeObject(forKey: actionsKey)
    return queue
  }

  /// The same action ids `PlayerWidgets.kt` accepts.
  static func isValid(_ action: String) -> Bool {
    action.range(
      of: #"^(toggle|play|pause|sleep:(off|[0-9]{1,3})|pick:(entry:(world|[0-2])|mix:.{1,64}))$"#,
      options: .regularExpression) != nil
  }

  /// The cover by file name inside this process's view of the group folder.
  static func coverURL(_ path: String) -> URL? {
    guard !path.isEmpty, let folder else { return nil }
    return folder.appendingPathComponent((path as NSString).lastPathComponent)
  }
}

struct QuickStartPick: Codable, Hashable {
  var id: String
  var title: String
  var detail: String
}

/// `PlayerWidgetState.toJson()` in `lib/player_widgets.dart`.
struct PlayerWidgetState: Codable {
  var status: String
  var title: String
  var detail: String
  var cover: String
  /// Milliseconds since the epoch; 0 when no timer runs.
  var sleepEnd: Double
  var sleepLength: Double
  var sleepLeft: Int
  var picks: [QuickStartPick]
  var labels: [String: String]
  /// The app's language reads from right to left; nil before the app ran.
  var rtl: Bool?

  static let empty = PlayerWidgetState(
    status: "empty", title: "", detail: "", cover: "", sleepEnd: 0, sleepLength: 0,
    sleepLeft: 0, picks: [], labels: [:])

  /// The widget gallery's sample.
  static var preview: PlayerWidgetState {
    let vi = isVietnamese
    return PlayerWidgetState(
      status: "paused",
      title: vi ? "Đài quan sát mưa" : "Rain Observatory",
      detail: vi ? "Mưa ngoài trời" : "Outdoor rain",
      cover: "", sleepEnd: 0, sleepLength: 0, sleepLeft: 0,
      picks: [
        QuickStartPick(id: "entry:world", title: vi ? "Đài quan sát mưa" : "Rain Observatory", detail: ""),
        QuickStartPick(id: "entry:0", title: vi ? "Mưa" : "Rainfall", detail: ""),
        QuickStartPick(id: "entry:1", title: vi ? "Gió đồng" : "Field wind", detail: ""),
      ],
      labels: [:])
  }

  init(
    status: String, title: String, detail: String, cover: String, sleepEnd: Double,
    sleepLength: Double, sleepLeft: Int, picks: [QuickStartPick], labels: [String: String]
  ) {
    self.status = status
    self.title = title
    self.detail = detail
    self.cover = cover
    self.sleepEnd = sleepEnd
    self.sleepLength = sleepLength
    self.sleepLeft = sleepLeft
    self.picks = picks
    self.labels = labels
  }

  init(from decoder: Decoder) throws {
    let values = try decoder.container(keyedBy: CodingKeys.self)
    status = try values.decodeIfPresent(String.self, forKey: .status) ?? "empty"
    title = try values.decodeIfPresent(String.self, forKey: .title) ?? ""
    detail = try values.decodeIfPresent(String.self, forKey: .detail) ?? ""
    cover = try values.decodeIfPresent(String.self, forKey: .cover) ?? ""
    sleepEnd = try values.decodeIfPresent(Double.self, forKey: .sleepEnd) ?? 0
    sleepLength = try values.decodeIfPresent(Double.self, forKey: .sleepLength) ?? 0
    sleepLeft = try values.decodeIfPresent(Int.self, forKey: .sleepLeft) ?? 0
    picks = try values.decodeIfPresent([QuickStartPick].self, forKey: .picks) ?? []
    labels = try values.decodeIfPresent([String: String].self, forKey: .labels) ?? [:]
    rtl = try values.decodeIfPresent(Bool.self, forKey: .rtl)
  }

  var playing: Bool { status == "playing" || status == "loading" }
  var isEmpty: Bool { status == "empty" }

  /// The running sleep timer as seen at [date]; nil when none runs.
  func timer(at date: Date = Date()) -> ClosedRange<Date>? {
    guard !isEmpty, sleepEnd > 0 else { return nil }
    let end = Date(timeIntervalSince1970: sleepEnd / 1000)
    guard end > date else { return nil }
    let start = end.addingTimeInterval(-max(sleepLength / 1000, 1))
    return min(start, date)...end
  }

  func label(_ key: String) -> String {
    if let sent = labels[key], !sent.isEmpty { return sent }
    return (PlayerWidgetState.isVietnamese ? Self.vi : Self.en)[key] ?? ""
  }

  static var isVietnamese: Bool {
    Locale.preferredLanguages.first?.hasPrefix("vi") == true
  }

  // Shown only before the app has sent its own strings.
  private static let en = [
    "play": "Play", "pause": "Pause", "open": "Open Sonvella", "empty": "Nothing playing",
    "emptyHint": "Tap to open", "loading": "Preparing…", "error": "Couldn’t start · tap to open",
    "quick": "Quick start", "sleep": "Sleep timer", "sleepIn": "Sleeps in", "sleepOff": "Off",
    "sleepSet": "Set sleep timer to {n} min", "start": "Start {name}", "min": "{n} min",
    "left": "{n} min left", "gallery": "Play, pause and the sleep timer",
  ]
  private static let vi = [
    "play": "Phát", "pause": "Tạm dừng", "open": "Mở Sonvella", "empty": "Chưa phát gì",
    "emptyHint": "Chạm để mở", "loading": "Đang chuẩn bị…", "error": "Không phát được · chạm để mở",
    "quick": "Nghe nhanh", "sleep": "Hẹn giờ tắt", "sleepIn": "Ngủ sau", "sleepOff": "Tắt",
    "sleepSet": "Hẹn giờ ngủ {n} phút", "start": "Phát {name}", "min": "{n} phút",
    "left": "còn {n} phút", "gallery": "Phát, tạm dừng và hẹn giờ ngủ",
  ]
}

#if canImport(ActivityKit)
/// The sleep-timer Live Activity: shown while a timer runs and sound plays.
@available(iOS 16.2, *)
struct SleepTimerAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    var title: String
    var detail: String
    var start: Date
    var end: Date
    var cover: String
  }

  var app = "Sonvella"
}
#endif
