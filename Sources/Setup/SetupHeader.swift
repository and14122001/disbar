import SwiftUI

struct SetupHeader: View {
    let title: String
    let subtitle: String
    var iconSize: CGFloat?

    var body: some View {
        VStack(spacing: 8) {
            if let iconSize {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: iconSize, height: iconSize)
                    .accessibilityHidden(true)
            }
            Text(NSLocalizedString(title, comment: "Setup heading"))
                .font(.title.bold())
            Text(NSLocalizedString(subtitle, comment: "Setup description"))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 10)
    }
}
