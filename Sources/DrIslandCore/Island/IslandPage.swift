import Foundation

/// The island's two pages: today's overview and the manager's «Gestão» page.
public enum IslandPage: Int, CaseIterable, Sendable {
    case overview, management

    public var title: String {
        switch self {
        case .overview: return "Resumo"
        case .management: return "Gestão"
        }
    }

    /// Nothing of the page shows at this point of the swipe (0 = overview, 1 = management).
    public func isOffScreen(progress: Double) -> Bool {
        switch self {
        case .overview: return progress >= 1
        case .management: return progress <= 0
        }
    }
}
