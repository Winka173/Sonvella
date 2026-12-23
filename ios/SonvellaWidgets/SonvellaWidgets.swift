import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

// The player widgets (docs/UX_REDESIGN.md §12). They draw only what the app
// wrote to the App Group; the countdown and the timer ring are the system's
// own live views, so nothing refreshes per second.

@main
struct SonvellaWidgets: WidgetBundle {
  var body: some Widget {
    PlayerWidget()
    SleepTimerLiveActivity()
  }
}

struct PlayerWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: PlayerWidgetStore.kind, provider: PlayerProvider()) { entry in
      PlayerWidgetView(entry: entry)
    }
    .configurationDisplayName("Sonvella")
    .description(PlayerWidgetState.empty.label("gallery"))
    .supportedFamilies([
      .systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline,
    ])
  }
}

struct PlayerEntry: TimelineEntry {
  let date: Date
  let state: PlayerWidgetState
}

struct PlayerProvider: TimelineProvider {
  func placeholder(in context: Context) -> PlayerEntry {
    PlayerEntry(date: Date(), state: .preview)
  }

  func getSnapshot(in context: Context, completion: @escaping (PlayerEntry) -> Void) {
    let state = PlayerWidgetStore.readState()
    completion(PlayerEntry(date: Date(), state: context.isPreview && state.isEmpty ? .preview : state))
  }

  /// The app reloads the timeline on every change; the only change it does
  /// not send is the timer running out, so that gets its own entry.
  func getTimeline(in context: Context, completion: @escaping (Timeline<PlayerEntry>) -> Void) {
    let now = Date()
    let state = PlayerWidgetStore.readState()
    var entries = [PlayerEntry(date: now, state: state)]
    if let timer = state.timer(at: now) {
      entries.append(PlayerEntry(date: timer.upperBound, state: state))
    }
    completion(Timeline(entries: entries, policy: .never))
  }
}

// MARK: - Look

enum Palette {
  // Dark only, like the app (D27): the stage's night ground and moonlight.
  static let ground = color(0x07080E)
  static let ink = color(0xF4EFE6)
  static let soft = color(0xBEBACB)
  static let raised = color(0x1C1F2B)

  private static func color(_ hex: UInt32) -> Color {
    Color(
      red: Double((hex >> 16) & 0xFF) / 255,
      green: Double((hex >> 8) & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255)
  }
}

extension Font {
  /// The stage's display face (bundled through UIAppFonts).
  static func display(_ size: CGFloat) -> Font {
    .custom("Spectral-Light", size: size, relativeTo: .headline)
  }
}

func coverImage(_ path: String) -> UIImage? {
  guard let url = PlayerWidgetStore.coverURL(path) else { return nil }
  return UIImage(contentsOfFile: url.path)
}

/// The entry's picture in a circle; while a timer runs, a ring around it
/// shows the share left (the stage's waning moon).
struct Moon: View {
  let state: PlayerWidgetState
  let timer: ClosedRange<Date>?
  let size: CGFloat

  var body: some View {
    ZStack {
      if let timer {
        ProgressView(timerInterval: timer, countsDown: true) {
          EmptyView()
        } currentValueLabel: {
          EmptyView()
        }
        .progressViewStyle(.circular)
        .tint(Palette.ink)
      }
      disc
        .clipShape(Circle())
        .padding(timer == nil ? 0 : size * 0.14)
    }
    .frame(width: size, height: size)
    .accessibilityHidden(true)
  }

  @ViewBuilder private var disc: some View {
    if !state.isEmpty, let image = coverImage(state.cover) {
      Image(uiImage: image).resizable().scaledToFill()
    } else {
      Circle().strokeBorder(Palette.soft, lineWidth: 1.5)
    }
  }
}

/// The second line: the countdown while a timer runs, else the detail.
struct StatusLine: View {
  let state: PlayerWidgetState
  let timer: ClosedRange<Date>?

  var body: some View {
    Group {
      if state.isEmpty {
        Text(state.label("emptyHint"))
      } else if state.status == "error" {
        Text(state.label("error"))
      } else if state.status == "loading" {
        Text(state.label("loading"))
      } else if let timer {
        Text(state.label("sleepIn") + " ") + Text(timerInterval: timer, countsDown: true)
      } else {
        Text(state.detail)
      }
    }
    .font(.system(size: 13))
    .monospacedDigit()
    .foregroundStyle(Palette.soft)
    .lineLimit(1)
    .minimumScaleFactor(timer == nil ? 1 : 0.6)
  }
}

/// The paper pill: the stage's one primary control.
struct PlayPill: View {
  let state: PlayerWidgetState

  var body: some View {
    Button(intent: TogglePlaybackIntent()) {
      Image(systemName: state.playing ? "pause.fill" : "play.fill")
        .font(.system(size: 15, weight: .semibold))
        .foregroundStyle(Palette.ground)
        .frame(width: 48, height: 34)
        .background(Capsule().fill(Palette.ink))
        .opacity(state.status == "loading" ? 0.6 : 1)
    }
    .buttonStyle(.plain)
    .accessibilityLabel(state.playing ? state.label("pause") : "\(state.label("play")) \(state.title)")
  }
}

// MARK: - Families

/// Home faces are pinned to the widget's real size, top edge first: a face
/// taller than the widget is cut at the bottom only, never at both edges.
struct PinTop: ViewModifier {
  let active: Bool
  func body(content: Content) -> some View {
    if active {
      GeometryReader { geo in
        content.frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading).clipped()
      }
    } else {
      content
    }
  }
}

struct PlayerWidgetView: View {
  let entry: PlayerEntry
  @Environment(\.widgetFamily) private var family
  @Environment(\.layoutDirection) private var systemDirection

  var body: some View {
    let state = entry.state
    let timer = state.timer(at: entry.date)
    Group {
      switch family {
      case .systemMedium: MediumPlayer(state: state, timer: timer)
      case .accessoryCircular: CircularPlayer(state: state, timer: timer)
      case .accessoryRectangular: RectangularPlayer(state: state, timer: timer)
      case .accessoryInline: InlinePlayer(state: state, timer: timer)
      default: SmallPlayer(state: state, timer: timer)
      }
    }
    .environment(\.layoutDirection, state.rtl.map { $0 ? .rightToLeft : .leftToRight } ?? systemDirection)
    .modifier(PinTop(active: ![.accessoryCircular, .accessoryRectangular, .accessoryInline].contains(family)))
    .containerBackground(for: .widget) {
      switch family {
      case .accessoryCircular, .accessoryRectangular, .accessoryInline: Color.clear
      default: Palette.ground
      }
    }
  }
}

struct Heading: View {
  let state: PlayerWidgetState
  let size: CGFloat

  var body: some View {
    Text(state.isEmpty ? state.label("empty") : state.title)
      .font(.display(size))
      .foregroundStyle(Palette.ink)
      .lineLimit(1)
  }
}

struct SmallPlayer: View {
  let state: PlayerWidgetState
  let timer: ClosedRange<Date>?

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .top) {
        Moon(state: state, timer: timer, size: 56)
        Spacer(minLength: 4)
        if !state.isEmpty { PlayPill(state: state) }
      }
      Spacer(minLength: 6)
      Heading(state: state, size: 18)
      StatusLine(state: state, timer: timer)
    }
  }
}

struct MediumPlayer: View {
  let state: PlayerWidgetState
  let timer: ClosedRange<Date>?

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 10) {
        Moon(state: state, timer: timer, size: 44)
        VStack(alignment: .leading, spacing: 1) {
          Heading(state: state, size: 17)
          StatusLine(state: state, timer: timer)
        }
        Spacer(minLength: 4)
        if !state.isEmpty { PlayPill(state: state) }
      }
      if !state.picks.isEmpty {
        HStack(spacing: 6) {
          ForEach(state.picks.prefix(3), id: \.id) { pick in
            Button(intent: StartMixIntent(pick: pick.id)) {
              VStack(alignment: .leading, spacing: 0) {
                Text(pick.title)
                  .font(.system(size: 12, weight: .medium))
                  .foregroundStyle(Palette.ink)
                Text(pick.detail)
                  .font(.system(size: 10))
                  .foregroundStyle(Palette.soft)
              }
              .lineLimit(1)
              .frame(maxWidth: .infinity, alignment: .leading)
              .padding(.horizontal, 8)
              .padding(.vertical, 6)
              .background(RoundedRectangle(cornerRadius: 10).fill(Palette.raised))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(state.label("start").replacingOccurrences(of: "{name}", with: pick.title))
          }
        }
      }
      HStack(spacing: 6) {
        ForEach([15, 30, 60], id: \.self) { minutes in
          SleepChip(
            text: state.label("min").replacingOccurrences(of: "{n}", with: "\(minutes)"),
            spoken: state.label("sleepSet").replacingOccurrences(of: "{n}", with: "\(minutes)"),
            minutes: minutes, active: state.playing)
          .disabled(!state.playing)
        }
        SleepChip(
          text: state.label("sleepOff"),
          spoken: "\(state.label("sleep")): \(state.label("sleepOff"))",
          minutes: 0, active: timer != nil)
      }
    }
  }
}

struct SleepChip: View {
  let text: String
  let spoken: String
  let minutes: Int
  /// "Off" only reads as a control while a timer runs.
  let active: Bool

  var body: some View {
    Button(intent: SleepTimerIntent(minutes: minutes)) {
      Text(text)
        .font(.system(size: 12, weight: .medium))
        .monospacedDigit()
        .foregroundStyle(active ? Palette.ink : Palette.soft)
        .lineLimit(1)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .background(Capsule().strokeBorder(Palette.soft.opacity(0.5), lineWidth: 1))
    }
    .buttonStyle(.plain)
    .accessibilityLabel(spoken)
  }
}

struct CircularPlayer: View {
  let state: PlayerWidgetState
  let timer: ClosedRange<Date>?

  var body: some View {
    ZStack {
      AccessoryWidgetBackground()
      if let timer {
        ProgressView(timerInterval: timer, countsDown: true) {
          EmptyView()
        } currentValueLabel: {
          EmptyView()
        }
        .progressViewStyle(.circular)
      } else {
        Circle().strokeBorder(lineWidth: 2.5)
      }
      if state.isEmpty {
        Image(systemName: "moon.stars").font(.system(size: 18))
          .accessibilityLabel(state.label("open"))
      } else {
        Button(intent: TogglePlaybackIntent()) {
          Image(systemName: state.playing ? "pause.fill" : "play.fill")
            .font(.system(size: 26, weight: .semibold))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(state.playing ? state.label("pause") : "\(state.label("play")) \(state.title)")
      }
    }
    .widgetAccentable()
  }
}

struct RectangularPlayer: View {
  let state: PlayerWidgetState
  let timer: ClosedRange<Date>?

  var body: some View {
    HStack(spacing: 8) {
      VStack(alignment: .leading, spacing: 0) {
        Text(state.isEmpty ? state.label("empty") : state.title)
          .font(.headline)
          .widgetAccentable()
          .lineLimit(1)
        Group {
          if state.isEmpty {
            Text(state.label("emptyHint"))
          } else if let timer {
            Text(state.label("sleepIn") + " ") + Text(timerInterval: timer, countsDown: true)
          } else {
            Text(state.detail)
          }
        }
        .font(.caption)
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(timer == nil ? 1 : 0.6)
      }
      Spacer(minLength: 0)
      if !state.isEmpty {
        Button(intent: TogglePlaybackIntent()) {
          Image(systemName: state.playing ? "pause.fill" : "play.fill")
            .font(.system(size: 22, weight: .semibold))
            .frame(width: 44, height: 44)
            .background(Circle().strokeBorder(lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(state.playing ? state.label("pause") : "\(state.label("play")) \(state.title)")
      }
    }
  }
}

struct InlinePlayer: View {
  let state: PlayerWidgetState
  let timer: ClosedRange<Date>?

  var body: some View {
    if state.isEmpty {
      Label(state.label("open"), systemImage: "moon.stars")
    } else if let timer {
      Label {
        Text(state.title + " · ") + Text(timerInterval: timer, countsDown: true)
      } icon: {
        Image(systemName: "moon.fill")
      }
    } else {
      Label(state.title, systemImage: state.playing ? "speaker.wave.2.fill" : "moon")
    }
  }
}

// MARK: - Sleep timer Live Activity

struct SleepTimerLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: SleepTimerAttributes.self) { context in
      let state = context.state
      HStack(spacing: 12) {
        LiveMoon(cover: state.cover, size: 48)
        VStack(alignment: .leading, spacing: 2) {
          Text(state.title).font(.display(18)).foregroundStyle(Palette.ink).lineLimit(1)
          Text(state.detail).font(.system(size: 13)).foregroundStyle(Palette.soft).lineLimit(1)
        }
        Spacer(minLength: 8)
        Text(timerInterval: state.start...state.end, countsDown: true)
          .font(.system(size: 22, weight: .medium))
          .monospacedDigit()
          .foregroundStyle(Palette.ink)
          .multilineTextAlignment(.trailing)
          .frame(maxWidth: 90)
      }
      .padding(16)
      .activityBackgroundTint(Palette.ground)
      .activitySystemActionForegroundColor(Palette.ink)
    } dynamicIsland: { context in
      let state = context.state
      return DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          LiveMoon(cover: state.cover, size: 40)
        }
        DynamicIslandExpandedRegion(.trailing) {
          Text(timerInterval: state.start...state.end, countsDown: true)
            .font(.system(size: 20, weight: .medium))
            .monospacedDigit()
            .frame(maxWidth: 80)
        }
        DynamicIslandExpandedRegion(.bottom) {
          Text(state.title).font(.display(16)).lineLimit(1)
        }
      } compactLeading: {
        Image(systemName: "moon.fill")
      } compactTrailing: {
        Text(timerInterval: state.start...state.end, countsDown: true)
          .monospacedDigit()
          .lineLimit(1)
          .minimumScaleFactor(0.6)
          .frame(maxWidth: 44)
      } minimal: {
        Image(systemName: "moon.fill")
      }
    }
  }
}

struct LiveMoon: View {
  let cover: String
  let size: CGFloat

  var body: some View {
    Group {
      if let image = coverImage(cover) {
        Image(uiImage: image).resizable().scaledToFill()
      } else {
        Circle().fill(Palette.raised)
      }
    }
    .frame(width: size, height: size)
    .clipShape(Circle())
    .accessibilityHidden(true)
  }
}
