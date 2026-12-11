import Foundation
import Capacitor
import ActivityKit

// Capacitor bridge for the set-day Live Activity. Called from index.html as
// Capacitor.nativePromise("SetLive", "sync" | "end" | "available", {...}).
@objc(SetLivePlugin)
public class SetLivePlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "SetLivePlugin"
    public let jsName = "SetLive"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "available", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "sync", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "end", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "drain", returnType: CAPPluginReturnPromise)
    ]

    // Presses of the card's button that the web app has not applied yet.
    @objc func drain(_ call: CAPPluginCall) {
        if #available(iOS 16.2, *) {
            call.resolve(["n": SetLiveStore.drain()])
        } else {
            call.resolve(["n": 0])
        }
    }

    @objc func available(_ call: CAPPluginCall) {
        if #available(iOS 16.2, *) {
            call.resolve(["ok": ActivityAuthorizationInfo().areActivitiesEnabled])
        } else {
            call.resolve(["ok": false, "reason": "ios"])
        }
    }

    // Starts the activity when none is running, otherwise updates it.
    @objc func sync(_ call: CAPPluginCall) {
        if #available(iOS 16.2, *) {
            let title = call.getString("title") ?? ""
            let state = SetLiveAttributes.ContentState(
                nowNo: call.getString("nowNo") ?? "",
                nowPlace: call.getString("nowPlace") ?? "",
                nextNo: call.getString("nextNo") ?? "",
                nextPlace: call.getString("nextPlace") ?? "",
                done: call.getInt("done") ?? 0,
                total: call.getInt("total") ?? 0,
                first: call.getString("first") ?? "",
                last: call.getString("last") ?? "",
                lastStep: call.getBool("lastStep") ?? false)
            let steps = (call.getArray("steps") ?? []).compactMap { $0 as? [String: Any] }
            SetLiveStore.setQueue(steps)
            Task {
                let content = ActivityContent(state: state, staleDate: nil)
                for activity in Activity<SetLiveAttributes>.activities {
                    if activity.activityState == .active && activity.attributes.title == title {
                        await activity.update(content)
                        call.resolve(["ok": true, "started": false])
                        return
                    }
                    await activity.end(nil, dismissalPolicy: .immediate)
                }
                guard ActivityAuthorizationInfo().areActivitiesEnabled else {
                    call.resolve(["ok": false, "reason": "disabled"])
                    return
                }
                do {
                    _ = try Activity<SetLiveAttributes>.request(
                        attributes: SetLiveAttributes(title: title), content: content, pushType: nil)
                    call.resolve(["ok": true, "started": true])
                } catch {
                    call.resolve(["ok": false, "reason": error.localizedDescription])
                }
            }
        } else {
            call.resolve(["ok": false, "reason": "ios"])
        }
    }

    @objc func end(_ call: CAPPluginCall) {
        if #available(iOS 16.2, *) {
            Task {
                SetLiveStore.clear()
                for activity in Activity<SetLiveAttributes>.activities {
                    await activity.end(nil, dismissalPolicy: .immediate)
                }
                call.resolve(["ok": true])
            }
        } else {
            call.resolve(["ok": false, "reason": "ios"])
        }
    }
}
