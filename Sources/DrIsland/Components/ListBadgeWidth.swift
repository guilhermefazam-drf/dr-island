import SwiftUI

private struct ListBadgeWidthKey: EnvironmentKey { static let defaultValue: CGFloat? = nil }

extension EnvironmentValues {
    /// The widest badge a card's rows can show between the key and the title (`ListRow.afterKey`): every row's takes that width,
    /// so the titles start in the same column. Nil lets each take its own.
    var listBadgeWidth: CGFloat? {
        get { self[ListBadgeWidthKey.self] }
        set { self[ListBadgeWidthKey.self] = newValue }
    }
}
