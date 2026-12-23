import SwiftUI

@main
enum DisbarMain {
    @MainActor static func main() {
        if CommandLine.arguments.dropFirst().first == "--restore" {
            Task { @MainActor in
                FileAccess.restoreBookmarks()
                let ok = await Uninstaller.restore()
                // The app is being removed either way; don't leave a Login Item pointing at it.
                LoginItemManager.setEnabled(false)
                exit(ok ? 0 : 1)
            }
            dispatchMain()
        }
        DisbarApp.main()
    }
}
