import Foundation
enum IndicatorAudience: String, CaseIterable, Identifiable, Sendable {
    case allApps, untrustedApps
    var id: Self { self }
    var title: String {
        switch self {
        case .allApps: NSLocalizedString("All Apps", comment: "Indicator audience")
        case .untrustedApps: NSLocalizedString("Untrusted Apps", comment: "Indicator audience")
        }
    }
    private static let key = "indicatorShowFor"
    static var saved: IndicatorAudience {
        get { UserDefaults.standard.string(forKey: key).flatMap(Self.init) ?? .untrustedApps }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: key) }
    }
}
