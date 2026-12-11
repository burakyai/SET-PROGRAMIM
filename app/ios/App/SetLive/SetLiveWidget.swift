import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

// Live Activity of a set day: a flight-tracker style card. The two ends of the track are the first and
// the last scene of the day, the clapper moves forward as scenes are marked as shot.

private let accent = Color(red: 0.96, green: 0.77, blue: 0.09)
private let ink = Color(red: 0.055, green: 0.051, blue: 0.047)
private let dim = Color.white.opacity(0.62)

private func clapperName() -> String {
    if #available(iOS 17.0, *) { return "movieclapper.fill" }
    return "film.fill"
}

@main
struct SetLiveBundle: WidgetBundle {
    var body: some Widget {
        SetLiveWidget()
    }
}

struct SetLiveWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SetLiveAttributes.self) { context in
            LockScreenView(title: context.attributes.title, state: context.state)
                .activityBackgroundTint(ink)
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Labeled(label: "ŞİMDİ", value: context.state.nowNo, color: accent, alignment: .leading)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Labeled(label: "SIRADAKİ", value: context.state.nextNo.isEmpty ? "—" : context.state.nextNo,
                            color: .white, alignment: .trailing)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        Track(done: context.state.done, total: context.state.total)
                        HStack {
                            Text(context.state.nowPlace)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Text("\(context.state.done)/\(context.state.total)")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(dim)
                            ShotButton(lastStep: context.state.lastStep, compact: true)
                        }
                    }
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Image(systemName: clapperName()).foregroundColor(accent)
                    Text(context.state.nowNo)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            } compactTrailing: {
                Text("\(context.state.done)/\(context.state.total)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(accent)
            } minimal: {
                Image(systemName: clapperName()).foregroundColor(accent)
            }
            .keylineTint(accent)
        }
    }
}

// Lock screen / notification banner presentation.
struct LockScreenView: View {
    let title: String
    let state: SetLiveAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: clapperName())
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(accent)
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(dim)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text("\(state.done)/\(state.total) çekildi")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(accent)
            }
            HStack(alignment: .center, spacing: 10) {
                End(value: state.first)
                Track(done: state.done, total: state.total)
                End(value: state.last)
            }
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ŞİMDİ").font(.system(size: 10, weight: .heavy)).foregroundColor(accent)
                    Text(state.nowPlace.isEmpty ? "Sahne \(state.nowNo)" : "\(state.nowNo) · \(state.nowPlace)")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(state.nextNo.isEmpty ? "Son sahne" : "Sıradaki: \(state.nextNo)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(dim)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                ShotButton(lastStep: state.lastStep, compact: false)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

// "Çekildi": marks the current scene as shot and moves to the next one without opening the app (iOS 17+).
private struct ShotButton: View {
    let lastStep: Bool
    let compact: Bool

    var body: some View {
        if #available(iOS 17.0, *) {
            Button(intent: SetLiveNextIntent()) {
                HStack(spacing: 5) {
                    Image(systemName: "checkmark")
                    Text(lastStep ? "Bitti" : "Çekildi")
                    if !lastStep { Image(systemName: "chevron.right") }
                }
                .font(.system(size: compact ? 13 : 15, weight: .heavy))
                .foregroundColor(ink)
                .padding(.horizontal, compact ? 12 : 16)
                .padding(.vertical, compact ? 7 : 10)
                .background(Capsule().fill(accent))
            }
            .buttonStyle(.plain)
        }
    }
}

// One end of the track: a scene number in large type.
private struct End: View {
    let value: String
    var body: some View {
        Text(value)
            .font(.system(size: 24, weight: .heavy, design: .rounded))
            .foregroundColor(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(maxWidth: 84)
            .layoutPriority(1)
    }
}

private struct Labeled: View {
    let label: String
    let value: String
    let color: Color
    let alignment: HorizontalAlignment
    var body: some View {
        VStack(alignment: alignment, spacing: 1) {
            Text(label).font(.system(size: 10, weight: .heavy)).foregroundColor(dim)
            Text(value)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
    }
}

// The route line with the clapper on it.
private struct Track: View {
    let done: Int
    let total: Int
    private let knob: CGFloat = 24

    var body: some View {
        GeometryReader { geo in
            let fraction = total > 0 ? min(1, max(0, CGFloat(done) / CGFloat(total))) : 0
            let travel = max(0, geo.size.width - knob)
            let x = travel * fraction
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.2)).frame(height: 4)
                Capsule().fill(accent).frame(width: x + knob / 2, height: 4)
                Image(systemName: clapperName())
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(ink)
                    .frame(width: knob, height: knob)
                    .background(Circle().fill(accent))
                    .offset(x: x)
            }
            .frame(width: geo.size.width, height: knob, alignment: .leading)
        }
        .frame(height: knob)
    }
}
