import SwiftUI

struct SetupFooter: View {
    let step: SetupView.Step?
    var waiting: LocalizedStringKey?
    var primary: LocalizedStringKey = "Continue"
    var primaryEnabled = true
    var onBack: (() -> Void)?
    let onPrimary: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            if let waiting {
                ProgressView().controlSize(.small)
                Text(waiting)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else if let step {
                Text("Step \(step.rawValue) of 3")
                    .font(.subheadline)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
            if let onBack { Button("Back", action: onBack) }
            Button(primary, action: onPrimary)
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(!primaryEnabled)
        }
    }
}
