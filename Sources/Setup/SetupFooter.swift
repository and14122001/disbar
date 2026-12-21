import SwiftUI

struct SetupFooter: View {
    let step: SetupView.Step?
    var waiting: String?
    var primary = "Continue"
    var primaryEnabled = true
    var onBack: (() -> Void)?
    let onPrimary: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            if let waiting {
                ProgressView().controlSize(.small)
                Text(NSLocalizedString(waiting, comment: "Setup progress"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else if let step {
                Text("Step \(step.rawValue) of 3")
                    .font(.subheadline)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
            if let onBack { Button("Back", action: onBack) }
            Button(NSLocalizedString(primary, comment: "Setup primary action"), action: onPrimary)
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(!primaryEnabled)
        }
    }
}
