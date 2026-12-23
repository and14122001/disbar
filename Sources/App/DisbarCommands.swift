import SwiftUI

/// Disbar's own menu items, added to the standard menus.
struct DisbarCommands: Commands {
    let window: WindowModel
    @Environment(\.openURL) private var openURL
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some Commands {
        CommandGroup(after: .appInfo) {
            Button("Check for Updates…") { UpdaterManager.shared.checkForUpdates() }
        }
        CommandGroup(replacing: .appSettings) {
            Button("Settings…", action: window.showSettings)
                .keyboardShortcut(",")
            Button("Permissions…", action: window.showPermissions)
            Divider()
            Button("Uninstall Disbar…") {
                Uninstaller.confirmAndUninstall { dismissWindow(id: "main") }
            }
        }
        // Disbar has no documents.
        CommandGroup(replacing: .newItem) {}
        CommandGroup(replacing: .help) {
            Button("Disbar Help") { open("https://github.com/stuible/disbar#readme") }
                .keyboardShortcut("?")
            Button("Release Notes") { open("https://github.com/stuible/disbar/releases/latest") }
            Divider()
            Button("Report an Issue…", action: reportIssue)
        }
    }

    private func open(_ address: String) {
        if let url = URL(string: address) { openURL(url) }
    }

    private func reportIssue() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let os = ProcessInfo.processInfo.operatingSystemVersionString
        let body = "**Disbar:** \(version)\n**macOS:** \(os)\n\n**What happened?**\n\n**What did you expect?**\n"
        let url = URL(string: "https://github.com/stuible/disbar/issues/new")?
            .appending(queryItems: [URLQueryItem(name: "body", value: body)])
        if let url { openURL(url) }
    }
}
