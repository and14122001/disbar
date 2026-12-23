import SwiftUI

/// Disbar's one window and its menus. macOS sizes the window to its content and places it.
struct DisbarApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        Window("Disbar", id: "main") {
            RootView(window: appDelegate.window)
                .windowFullScreenBehavior(.disabled)
        }
        .windowResizability(.contentSize)
        // Disbar opens the window itself, since it stays invisible when it starts at login.
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
        .commands { DisbarCommands(window: appDelegate.window) }
        .onChange(of: appDelegate.window.openRequests) {
            openWindow(id: "main")
            // Plain activate() doesn't bring an app that launched without a Dock icon to the front.
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
