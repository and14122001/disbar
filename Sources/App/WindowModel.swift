import AppKit
import Observation

/// What Disbar's window shows, and requests to open it from the app delegate and the menus.
@MainActor
@Observable
final class WindowModel {
    enum Screen: Equatable {
        case setup(SetupView.Step)
        /// The access step on its own, from the Permissions… menu item.
        case permissions
        case main
    }

    private(set) var screen = Screen.main
    /// Goes up by one each time the window should open or come to the front.
    private(set) var openRequests = 0
    /// What the open window shows. A new one each time it opens, so nothing in it is out of date.
    private(set) var content = AppModel()
    @ObservationIgnored private var isOpen = false

    /// Opens the window, or brings it to the front. Disbar has a Dock icon and menus only while it's open.
    func open() {
        if !isOpen {
            content = AppModel()
            screen = Self.firstScreen
        }
        NSApp.setActivationPolicy(.regular)
        openRequests += 1
    }

    func show(_ screen: Screen) { self.screen = screen }

    func showSettings() {
        // Leave setup only once Disbar has access to at least one location.
        if MenuBarHidingManager.shared.hasCompletedOnboarding || FileAccess.hasAny() { finishSetup() }
        open()
    }

    func showPermissions() {
        screen = MenuBarHidingManager.shared.hasCompletedOnboarding ? .permissions : .setup(.access)
        open()
    }

    func finishSetup() {
        MenuBarHidingManager.shared.hasCompletedOnboarding = true
        AccessRelauncher.consumeResume()
        AccessRelauncher.disarm()
        MenuBarHidingManager.shared.startIfActive()
        screen = .main
    }

    func didOpen() { isOpen = true }

    func didClose() {
        isOpen = false
        AccessRelauncher.disarm()
        AccessRelauncher.consumeResume()
        // Uninstalling closes the window first, and quits by itself once everything is restored.
        guard !Uninstaller.isRunning else { return }
        guard !MenuBarHidingManager.shared.isActive else {
            // Back to invisible: no Dock icon, no menu bar.
            NSApp.setActivationPolicy(.accessory)
            return
        }
        // Nothing to keep hidden, so quit. Changes may still be saving, and .terminateLater can't wait
        // for them: it hangs when something async, like uninstalling, asks to quit.
        Task {
            await MenuBarHidingManager.shared.pendingWrites()
            if !isOpen && !MenuBarHidingManager.shared.isActive { NSApp.terminate(nil) }
        }
    }

    private static var firstScreen: Screen {
        let isSetUp = MenuBarHidingManager.shared.hasCompletedOnboarding
        // Reopened after macOS quit Disbar while it waited for Full Disk Access: go back to that step.
        if AccessRelauncher.isResuming { return isSetUp ? .permissions : .setup(.access) }
        return isSetUp ? .main : .setup(.welcome)
    }
}
