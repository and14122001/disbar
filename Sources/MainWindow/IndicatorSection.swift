import SwiftUI

/// Protection Override indicator picker and its explanatory footer.
struct IndicatorSection: View {
    let model: AppModel

    var body: some View {
        Section {
            IndicatorPicker(selection: model.indicator) { indicator in
                withAnimation { model.setIndicator(indicator) }
            }
            if model.indicator != .none {
                Picker(selection: Binding(get: { model.audience }, set: { audience in
                    withAnimation { model.setAudience(audience) }
                })) {
                    ForEach(IndicatorAudience.allCases) { Text($0.title).tag($0) }
                } label: {
                    FormRowLabel(title: Text("Show it for"), subtitle: audienceSubtitle)
                }
                .pickerStyle(.menu)
            }
        } header: {
            Text("Protection Override Indicator")
        } footer: {
            Text(indicatorFooter)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .disabled(!model.preferencesAccess || !model.controlCenterAccess || model.isUnsupported
                  || !ProtectionOverrideManager.isPrivateAPIAvailable)
    }

    private var audienceSubtitle: Text? {
        guard model.audience == .untrustedApps else { return nil }
        return Text("Trusted apps, listed below, never show it.")
    }

    private var indicatorFooter: String {
        if !ProtectionOverrideManager.isPrivateAPIAvailable {
            return NSLocalizedString("Not supported on this version of macOS.", comment: "Indicator help")
        }
        if model.isUnsupported {
            let v = ProcessInfo.processInfo.operatingSystemVersion
            return String(format: NSLocalizedString("Disbar can't hide the menu bar icon on macOS %lld.%lld yet.", comment: "Indicator help"), v.majorVersion, v.minorVersion)
        }
        if !model.preferencesAccess || !model.controlCenterAccess {
            return NSLocalizedString("Allow access to Disbar's settings files to change this.", comment: "Indicator help")
        }
        return NSLocalizedString("The menu bar icon is what macOS shows when a Live Activity is hidden.", comment: "Indicator help")
    }
}
