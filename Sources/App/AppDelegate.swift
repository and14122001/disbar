import AppKit

/// Disbar's life outside its window: launching (invisibly at login), reopening and quitting.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let window = WindowModel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let isBackgroundLaunch = CommandLine.arguments.contains("--background") || LoginItemManager.wasLaunchedAtLogin
        let forceReapply = CommandLine.arguments.contains("--reapply")

        if AppMover.moveToApplicationsIfNeeded() { return }
        installTerminationSignalHandler()
        LoginItemManager.migrateLegacyLaunchAgent()
        _ = UpdaterManager.shared
        FileAccess.restoreBookmarks()

        MenuBarHidingManager.shared.migrateIndicatorSettings()
        MenuBarHidingManager.shared.startIfActive(forceReapply: forceReapply)

        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.willPowerOffNotification,
                                                          object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { AccessRelauncher.disarm() }
        }

        if !isBackgroundLaunch { window.open() }
    }

    private var terminationSource: DispatchSourceSignal?

    /// `kill`/launchd send SIGTERM, which skips applicationWillTerminate and would orphan the
    /// `log stream` child. Stop watchers first, then exit.
    private func installTerminationSignalHandler() {
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        source.setEventHandler {
            MenuBarHidingManager.shared.handleApplicationWillTerminate()
            exit(0)
        }
        source.resume()
        terminationSource = source
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        window.open()
        return false
    }

    /// `WindowModel.didClose()` decides, since Disbar usually keeps running without its window.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        AccessRelauncher.handleTermination()
        return .terminateNow
    }

    func applicationWillTerminate(_ notification: Notification) {
        MenuBarHidingManager.shared.handleApplicationWillTerminate()
    }
}
