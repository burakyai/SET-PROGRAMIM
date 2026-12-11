import UIKit
import Capacitor

// The app's own view controller: registers the plugins that live inside the app target.
class MainViewController: CAPBridgeViewController {
    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(SetLivePlugin())
    }
}
