import SwiftUI
struct MainStatusHeader: View {
    let model: AppModel
    private func L(_ key: String) -> String { NSLocalizedString(key, comment: "Main window status") }
    var body: StatusHeader {
        let warning = "exclamationmark.triangle.fill"
        if model.isUnsupported {
            let v = ProcessInfo.processInfo.operatingSystemVersion
            return StatusHeader(title: String(format: L("macOS %lld.%lld isn't supported yet"), v.majorVersion, v.minorVersion),
                message: L("Disbar can't hide the menu bar icon here. An update is on the way."),
                symbol: warning, color: .orange,
                action: .init(title: L("Check for Updates…")) { UpdaterManager.shared.checkForUpdates() })
        }
        let allow = StatusHeader.Action(title: L("Allow Access…"), prominent: true) { model.allowAccess() }
        switch model.access {
        case .none:
            return StatusHeader(title: L("Disbar needs attention"), message: L("Disbar lost access to its settings files, so the icon may come back."), symbol: warning, color: .orange, action: allow)
        case .partial where !model.preferencesAccess && model.hidesLiveActivity:
            return StatusHeader(title: L("The Live Activity can't be hidden"), message: L("Allow access to the Live Activity settings so Disbar can save this."), symbol: warning, color: .orange, action: allow)
        case .partial where !model.controlCenterAccess && !model.showsMenuBarIcon:
            return StatusHeader(title: L("The menu bar icon can't be hidden"), message: L("Allow access to the menu bar settings so Disbar can change it."), symbol: warning, color: .orange, action: allow)
        case .partial:
            return StatusHeader(title: L("Disbar needs access"), message: L("Allow access to both settings files to change what you see."), symbol: warning, color: .orange, action: allow)
        default: break
        }
        if let error = model.menuBarError {
            return StatusHeader(title: L("Disbar needs attention"), message: error, symbol: warning, color: .orange,
                action: .init(title: L("Try Again")) { model.retryMenuBarAction() })
        }
        if model.isApplyingChange {
            return StatusHeader(title: L(model.wantsAnyHiding ? "Disbar enabled" : "Disbar disabled"), message: L("Applying your change…"), symbol: nil, color: .secondary, inProgress: true)
        }
        switch model.iconCheck {
        case .hiding:
            return StatusHeader(title: L("Disbar enabled"),
                message: L(model.protectionOverrideAllowed ? "Hiding the menu bar icon…" : "Hiding the menu bar icon in the background…"),
                symbol: nil, color: .secondary, inProgress: true)
        case .failed where !model.protectionOverrideAllowed:
            return StatusHeader(title: L("Disbar needs attention"),
                message: L("Disbar tried removing the menu bar icon, but macOS never reported it gone. Allow Protection Override so Disbar can check the menu bar directly."),
                symbol: warning, color: .orange,
                action: .init(title: L("Allow Protection Override…")) { SystemSettingsLinks.openProtectionOverride() })
        case .failed:
            return StatusHeader(title: L("Disbar needs attention"),
                message: L("The menu bar icon is still showing. Disbar couldn't remove it and will keep trying every few minutes."),
                symbol: warning, color: .orange,
                action: .init(title: L("Try Again")) { model.retryMenuBarAction() })
        case .matches: break
        }
        if model.loginNeedsApproval {
            return StatusHeader(title: L("Open at login needs approval"), message: L("Allow Disbar in Login Items so it keeps working after a restart."),
                symbol: warning, color: .orange,
                action: .init(title: L("Open Login Items…")) { LoginItemManager.openLoginItemsSettings() })
        }
        guard model.wantsAnyHiding else {
            return StatusHeader(title: L("Disbar disabled"), message: L("macOS shows the Live Activity for every app."), symbol: "checkmark.circle.fill", color: .green)
        }
        if !model.protectionOverrideAllowed && !model.showsMenuBarIcon && model.untrustedInControl.isEmpty {
            return StatusHeader(title: L("Disbar enabled"),
                message: L("Disbar hides the menu bar icon automatically, but can't confirm it's gone without Protection Override."),
                symbol: "questionmark.circle.fill", color: .secondary,
                action: .init(title: L("Allow Protection Override…")) { SystemSettingsLinks.openProtectionOverride() })
        }
        if let app = model.untrustedInControl.first {
            let n = model.untrustedInControl.count - 1
            let msg = n == 0
                ? String(format: L("%@ isn't trusted, so %@ is showing."), app.displayName, model.indicator.noun)
                : String(format: L("%@ and %lld more aren't trusted, so %@ is showing."), app.displayName, n, model.indicator.noun)
            return StatusHeader(title: L("Disbar enabled"), message: msg, symbol: "info.circle.fill", color: .blue)
        }
        return StatusHeader(title: L("Disbar enabled"), message: onMessage, symbol: "checkmark.circle.fill", color: .green)
    }
    private var onMessage: String {
        switch (model.indicator, model.audience) {
        case (.none, _): L("Live Activities and the menu bar icon are hidden.")
        case (.menuBarIcon, .allApps): L("Live Activities are hidden. Apps show the menu bar icon instead.")
        case (.menuBarIcon, .untrustedApps): L("Trusted apps stay quiet. Other apps show the menu bar icon.")
        case (.liveActivity, .untrustedApps): L("Trusted apps stay quiet. Other apps show the Live Activity.")
        case (.liveActivity, .allApps): L("macOS shows the Live Activity for every app.")
        }
    }
}
