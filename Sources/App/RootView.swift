import SwiftUI

struct RootView: View {
    let window: WindowModel
    private var model: AppModel { window.content }

    var body: some View {
        Group {
            switch window.screen {
            case .setup(let step):
                SetupView(model: model, step: step, onStep: { window.show(.setup($0)) }, onDone: window.finishSetup)
            case .permissions:
                SetupView(model: model, step: .access, permissionsOnly: true, onDone: window.finishSetup)
            case .main:
                MainView(model: model)
            }
        }
        .onAppear(perform: window.didOpen)
        .onDisappear(perform: window.didClose)
        .onChange(of: model.access) { _, access in
            // Access was just granted: come back in front of System Settings.
            guard access == .full else { return }
            AccessRelauncher.disarm()
            window.open()
        }
    }
}
