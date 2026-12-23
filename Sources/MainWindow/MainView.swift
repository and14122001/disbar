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
            // As tall as its content, up to 670 pt. Past that it scrolls.
            .frame(maxHeight: 670)
            .fixedSize(horizontal: false, vertical: true)
            MainFooter(model: model)
        }
        .frame(width: 500)
        .task { await model.monitor() }
    }
}
