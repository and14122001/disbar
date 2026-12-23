import SwiftUI

/// First run: a three-step setup assistant in the same 500 pt window as the main view.
struct SetupView: View {
    enum Step: Int { case welcome = 1, access, choose }

    let model: AppModel
    let step: Step
    /// From the Permissions… menu item: show only the access step, then go back.
    var permissionsOnly = false
    var onStep: (Step) -> Void = { _ in }
    let onDone: () -> Void

    var body: some View {
        Group {
            switch step {
            case .welcome:
                WelcomeStep { onStep(.access) }
            case .access:
                AccessStep(model: model, permissionsOnly: permissionsOnly,
                           onBack: {
                               AccessRelauncher.disarm()
                               onStep(.welcome)
                           },
                           onContinue: {
                               AccessRelauncher.disarm()
                               if permissionsOnly { onDone() } else { onStep(.choose) }
                           })
            case .choose:
                ChooseStep(model: model, onBack: { onStep(.access) }, onDone: onDone)
            }
        }
        .frame(width: 500)
        .task { await model.monitor() }
    }
}
