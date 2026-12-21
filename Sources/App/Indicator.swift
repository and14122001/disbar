import Foundation
enum Indicator: String, CaseIterable, Identifiable, Sendable {
    case none, menuBarIcon, liveActivity
    var id: Self { self }
    var title: String {
        switch self {
        case .none: NSLocalizedString("None", comment: "Indicator choice")
        case .menuBarIcon: NSLocalizedString("Menu Bar Icon", comment: "Indicator choice")
        case .liveActivity: NSLocalizedString("Live Activity", comment: "Indicator choice")
        }
    }
    var noun: String {
        switch self {
        case .none: NSLocalizedString("nothing", comment: "Indicator noun")
        case .menuBarIcon: NSLocalizedString("the menu bar icon", comment: "Indicator noun")
        case .liveActivity: NSLocalizedString("the Live Activity", comment: "Indicator noun")
        }
    }
}
