import SwiftUI

/// The Disbar window after setup: a status header, the Protection Override Indicator picker,
/// General, and (for Untrusted Apps) the Trusted Apps list.
struct MainView: View {
    let model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    MainStatusHeader(model: model)
                }
                IndicatorSection(model: model)
                GeneralSection(model: model)
                if model.showsTrustedApps {
                    SelectedAppsSection(model: model)
                }
            }
            .formStyle(.grouped)
            MainFooter(model: model)
        }
        .frame(width: 500)
        // Like System Settings: the Form fills the window and scrolls, and the window can be made taller.
        // It opens at its minimum, which has room for everything but the Trusted Apps list.
        .frame(minHeight: 568, maxHeight: .infinity)
        .task { await model.monitor() }
    }
}
