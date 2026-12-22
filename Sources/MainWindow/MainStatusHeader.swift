import SwiftUI

/// The main window's status header: what Disbar is doing, chosen from the model's state.
/// Titles say only whether Disbar is enabled or disabled; the message carries the details.
struct MainStatusHeader: View {
    let model: AppModel

    var body: StatusHeader {
        let warning = "exclamationmark.triangle.fill"
        if model.isUnsupported {
            let version = ProcessInfo.processInfo.operatingSystemVersion
            return StatusHeader(
                title: String(format: String(localized: "macOS %lld.%lld isn't supported yet", comment: "Main window status"),
                             version.majorVersion, version.minorVersion),
                message: String(localized: "Disbar can't hide the menu bar icon here. An update is on the way.", comment: "Main window status"),
                symbol: warning, color: .orange,
                action: .init(title: String(localized: "Check for Updates…", comment: "Main window status")) { UpdaterManager.shared.checkForUpdates() })
        }
        let allowAccess = StatusHeader.Action(title: String(localized: "Allow Access…", comment: "Main window status"), prominent: true) {
            model.allowAccess()
        }
        switch model.access {
        case .none:
            return StatusHeader(title: String(localized: "Disbar needs attention", comment: "Main window status"),
                                message: String(localized: "Disbar lost access to its settings files, so the icon may come back.", comment: "Main window status"),
                                symbol: warning, color: .orange, action: allowAccess)
        case .partial where !model.preferencesAccess && model.hidesLiveActivity:
            return StatusHeader(title: String(localized: "The Live Activity can't be hidden", comment: "Main window status"),
                                message: String(localized: "Allow access to the Live Activity settings so Disbar can save this.", comment: "Main window status"),
                                symbol: warning, color: .orange, action: allowAccess)
        case .partial where !model.controlCenterAccess && !model.showsMenuBarIcon:
            return StatusHeader(title: String(localized: "The menu bar icon can't be hidden", comment: "Main window status"),
                                message: String(localized: "Allow access to the menu bar settings so Disbar can change it.", comment: "Main window status"),
                                symbol: warning, color: .orange, action: allowAccess)
        case .partial:
            // The indicator picker needs both files, so it stays disabled until both are allowed.
            return StatusHeader(title: String(localized: "Disbar needs access", comment: "Main window status"),
                                message: String(localized: "Allow access to both settings files to change what you see.", comment: "Main window status"),
                                symbol: warning, color: .orange, action: allowAccess)
        default:
            break
        }
        if let error = model.menuBarError {
            // Hiding or restoring the icon failed: try the same change again.
            return StatusHeader(title: String(localized: "Disbar needs attention", comment: "Main window status"), message: error, symbol: warning, color: .orange,
                                action: .init(title: String(localized: "Try Again", comment: "Main window status")) {
                                    model.retryMenuBarAction()
                                })
        }
        if model.isApplyingChange {
            return StatusHeader(title: model.wantsAnyHiding
                                    ? String(localized: "Disbar enabled", comment: "Main window status") : String(localized: "Disbar disabled", comment: "Main window status"),
                                message: String(localized: "Applying your change…", comment: "Main window status"),
                                symbol: nil, color: .secondary, inProgress: true)
        }
        switch model.iconCheck {
        case .hiding:
            return StatusHeader(title: String(localized: "Disbar enabled", comment: "Main window status"),
                                message: model.protectionOverrideAllowed
                                    ? String(localized: "Hiding the menu bar icon… macOS is showing it right now.", comment: "Main window status")
                                    : String(localized: "Hiding the menu bar icon in the background…", comment: "Main window status"),
                                symbol: nil, color: .secondary, inProgress: true)
        case .failed where !model.protectionOverrideAllowed:
            // Disbar tried, but macOS never reported the icon going away, and there's no way to look.
            return StatusHeader(title: String(localized: "Disbar needs attention", comment: "Main window status"),
                                message: String(localized: "Disbar tried removing the menu bar icon, but macOS never reported it gone. Allow Protection Override so Disbar can check the menu bar directly.", comment: "Main window status"),
                                symbol: warning, color: .orange,
                                action: .init(title: String(localized: "Allow Protection Override…", comment: "Main window status")) {
                                    SystemSettingsLinks.openProtectionOverride()
                                })
        case .failed:
            return StatusHeader(title: String(localized: "Disbar needs attention", comment: "Main window status"),
                                message: String(localized: "The menu bar icon is still showing. Disbar couldn't remove it and will keep trying every few minutes.", comment: "Main window status"),
                                symbol: warning, color: .orange,
                                action: .init(title: String(localized: "Try Again", comment: "Main window status")) { model.retryMenuBarAction() })
        case .matches:
            break
        }
        if model.loginNeedsApproval {
            return StatusHeader(title: String(localized: "Open at login needs approval", comment: "Main window status"),
                                message: String(localized: "Allow Disbar in Login Items so it keeps working after a restart.", comment: "Main window status"),
                                symbol: warning, color: .orange,
                                action: .init(title: String(localized: "Open Login Items…", comment: "Main window status")) { LoginItemManager.openLoginItemsSettings() })
        }
        guard model.wantsAnyHiding else {
            return StatusHeader(title: String(localized: "Disbar disabled", comment: "Main window status"), message: String(localized: "macOS shows the Live Activity for every app.", comment: "Main window status"),
                                symbol: "checkmark.circle.fill", color: .green)
        }
        if !model.protectionOverrideAllowed && !model.showsMenuBarIcon && model.untrustedInControl.isEmpty {
            // Without Protection Override Disbar can't read the menu bar, so it can't confirm the icon.
            // It still removes it, using what macOS writes to the log.
            let allow = StatusHeader.Action(title: String(localized: "Allow Protection Override…", comment: "Main window status")) {
                SystemSettingsLinks.openProtectionOverride()
            }
            return StatusHeader(title: String(localized: "Disbar enabled", comment: "Main window status"),
                                message: String(localized: "Disbar hides the menu bar icon automatically, but can't confirm it's gone without Protection Override.", comment: "Main window status"),
                                symbol: "questionmark.circle.fill", color: .secondary, action: allow)
        }
        if let app = model.untrustedInControl.first {
            let others = model.untrustedInControl.count - 1
            let message: String
            switch model.indicator {
            case .none:
                message = others == 0
                    ? String(format: String(localized: "%@ isn't trusted, but no indicator is shown.", comment: "Main window status"), app.displayName)
                    : String(localized: "\(app.displayName) and \(others) more aren't trusted, but no indicator is shown.", comment: "Main window status")
            case .menuBarIcon:
                message = others == 0
                    ? String(format: String(localized: "%@ isn't trusted, so the menu bar icon is showing.", comment: "Main window status"), app.displayName)
                    : String(localized: "\(app.displayName) and \(others) more aren't trusted, so the menu bar icon is showing.", comment: "Main window status")
            case .liveActivity:
                message = others == 0
                    ? String(format: String(localized: "%@ isn't trusted, so the Live Activity is showing.", comment: "Main window status"), app.displayName)
                    : String(localized: "\(app.displayName) and \(others) more aren't trusted, so the Live Activity is showing.", comment: "Main window status")
            }
            return StatusHeader(title: String(localized: "Disbar enabled", comment: "Main window status"), message: message,
                                symbol: "info.circle.fill", color: .blue)
        }
        return StatusHeader(title: String(localized: "Disbar enabled", comment: "Main window status"), message: onMessage,
                            symbol: "checkmark.circle.fill", color: .green)
    }

    private var onMessage: String {
        switch (model.indicator, model.audience) {
        case (.none, _): String(localized: "Live Activities and the menu bar icon are hidden.", comment: "Main window status")
        case (.menuBarIcon, .allApps): String(localized: "Live Activities are hidden. Apps show the menu bar icon instead.", comment: "Main window status")
        case (.menuBarIcon, .untrustedApps): String(localized: "Trusted apps stay quiet. Other apps show the menu bar icon.", comment: "Main window status")
        case (.liveActivity, .untrustedApps): String(localized: "Trusted apps stay quiet. Other apps show the Live Activity.", comment: "Main window status")
        case (.liveActivity, .allApps): String(localized: "macOS shows the Live Activity for every app.", comment: "Main window status")
        }
    }
}
