import ActivityKit
import AppIntents
import Foundation

// Shared by the app (starts and updates the activity) and the SetLive widget extension (draws it).
@available(iOS 16.2, *)
struct SetLiveAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var nowNo: String      // scene(s) being shot now, e.g. "41" or "43 + 45"
        var nowPlace: String   // set / location of the current scene
        var nextNo: String     // the user's next scene, empty when none is left
        var nextPlace: String
        var done: Int          // scenes already shot
        var total: Int         // scenes of the day
        var first: String      // first and last scene number of the day (the two ends of the track)
        var last: String
        var lastStep: Bool     // true when the "shot" button would finish the day
    }
    var title: String          // "Cuma 11 Aralık · Oruç"
}

// The app hands over the card contents for the next presses of the "shot" button ("steps"), so the button
// works while the web view is not running. Presses are counted in "pending" and replayed by the app later.
@available(iOS 16.2, *)
enum SetLiveStore {
    private static let queueKey = "setlive.queue"
    private static let indexKey = "setlive.index"
    private static let pendingKey = "setlive.pending"

    static func state(from o: [String: Any]) -> SetLiveAttributes.ContentState {
        func str(_ k: String) -> String { (o[k] as? String) ?? "" }
        func int(_ k: String) -> Int { (o[k] as? NSNumber)?.intValue ?? 0 }
        return SetLiveAttributes.ContentState(
            nowNo: str("nowNo"), nowPlace: str("nowPlace"), nextNo: str("nextNo"), nextPlace: str("nextPlace"),
            done: int("done"), total: int("total"), first: str("first"), last: str("last"),
            lastStep: (o["lastStep"] as? Bool) ?? false)
    }

    static func setQueue(_ steps: [[String: Any]]) {
        let d = UserDefaults.standard
        let clean = steps.filter { JSONSerialization.isValidJSONObject($0) }
        d.set(try? JSONSerialization.data(withJSONObject: clean), forKey: queueKey)
        d.set(0, forKey: indexKey)
    }

    static func clear() {
        let d = UserDefaults.standard
        d.removeObject(forKey: queueKey)
        d.set(0, forKey: indexKey)
    }

    // One press of the button: show the next step (or finish) and remember the press for the app.
    static func advance() async {
        let d = UserDefaults.standard
        guard let data = d.data(forKey: queueKey),
              let steps = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else { return }
        let i = d.integer(forKey: indexKey)
        guard i < steps.count else { return }
        let step = steps[i]
        d.set(i + 1, forKey: indexKey)
        d.set(d.integer(forKey: pendingKey) + 1, forKey: pendingKey)
        let finished = (step["end"] as? Bool) ?? false
        for activity in Activity<SetLiveAttributes>.activities {
            if finished {
                await activity.end(nil, dismissalPolicy: .immediate)
            } else {
                await activity.update(ActivityContent(state: state(from: step), staleDate: nil))
            }
        }
    }

    // Presses not yet applied by the app; reading them resets the counter.
    static func drain() -> Int {
        let d = UserDefaults.standard
        let n = d.integer(forKey: pendingKey)
        d.set(0, forKey: pendingKey)
        return n
    }
}

// The "Çekildi" button on the lock screen and in the Dynamic Island. Runs inside the app's process.
@available(iOS 17.0, *)
struct SetLiveNextIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Sahne çekildi"
    static var description = IntentDescription("Çekilen sahneyi işaretler ve sıradaki sahneye geçer.")

    init() {}

    func perform() async throws -> some IntentResult {
        await SetLiveStore.advance()
        return .result()
    }
}
