import SwiftUI

/// A Form row's label: an optional icon, a title, and an optional secondary subtitle.
struct FormRowLabel<Icon: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder var icon: Icon

    var body: some View {
        HStack(spacing: 8) {
            icon
            VStack(alignment: .leading, spacing: 2) {
                Text(NSLocalizedString(title, comment: "Form row title"))
                if let subtitle {
                    Text(NSLocalizedString(subtitle, comment: "Form row subtitle"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

extension FormRowLabel where Icon == EmptyView {
    init(title: String, subtitle: String? = nil) {
        self.init(title: title, subtitle: subtitle) { EmptyView() }
    }
}
