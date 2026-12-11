import ActivityKit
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
    }
    var title: String          // "Cuma 11 Aralık · Oruç"
}
