import AppIntents
import Foundation
import WidgetKit

// Compiled into both Runner and the SonvellaWidgets extension. As
// `AudioPlaybackIntent`s they run in the app's process, which the system
// launches in the background when needed, so sound starts without opening
// the app. Each queues the action for `lib/player_widgets.dart` and posts a
// Darwin notification that `PlayerWidgetBridge.swift` turns into a "wake".
// If iOS launches the app without a scene, Flutter may not start until the
// app is opened; the queue waits for it (checked on the Mac, see
// ios/MAC_AGENT_SUBMIT.md).

@available(iOS 17.0, *)
struct TogglePlaybackIntent: AudioPlaybackIntent {
  static let title: LocalizedStringResource = "Play or pause Sonvella"
  static let isDiscoverable = false

  init() {}

  func perform() async throws -> some IntentResult {
    let previous = PlayerWidgetStore.rawState
    PlayerWidgetStore.enqueue("toggle")
    await PlayerWidgetStore.awaitChange(from: previous)
    WidgetCenter.shared.reloadTimelines(ofKind: PlayerWidgetStore.kind)
    return .result()
  }
}

@available(iOS 17.0, *)
struct StartMixIntent: AudioPlaybackIntent {
  static let title: LocalizedStringResource = "Start a Sonvella mix"
  static let isDiscoverable = false

  /// `entry:world`, `entry:0`…`entry:2` or `mix:<name>`.
  @Parameter(title: "Mix")
  var pick: String

  init() {}

  init(pick: String) {
    self.pick = pick
  }

  func perform() async throws -> some IntentResult {
    let previous = PlayerWidgetStore.rawState
    PlayerWidgetStore.enqueue("pick:" + pick)
    await PlayerWidgetStore.awaitChange(from: previous)
    WidgetCenter.shared.reloadTimelines(ofKind: PlayerWidgetStore.kind)
    return .result()
  }
}

@available(iOS 17.0, *)
struct SleepTimerIntent: AudioPlaybackIntent {
  static let title: LocalizedStringResource = "Set the Sonvella sleep timer"
  static let isDiscoverable = false

  /// Minutes, 1–720; 0 cancels the timer.
  @Parameter(title: "Minutes")
  var minutes: Int

  init() {}

  init(minutes: Int) {
    self.minutes = minutes
  }

  func perform() async throws -> some IntentResult {
    let previous = PlayerWidgetStore.rawState
    PlayerWidgetStore.enqueue(minutes > 0 ? "sleep:\(min(minutes, 720))" : "sleep:off")
    await PlayerWidgetStore.awaitChange(from: previous)
    WidgetCenter.shared.reloadTimelines(ofKind: PlayerWidgetStore.kind)
    return .result()
  }
}
