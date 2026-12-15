import SwiftUI
import UIKit

@main
struct BoozeCruiseApp: App {
    init() {
        // Keep the screen awake while the app is open (compass in hand,
        // outdoors). Also set in ContentView.onAppear as a belt-and-braces.
        UIApplication.shared.isIdleTimerDisabled = true
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
