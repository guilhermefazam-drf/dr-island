import DrIslandCore
import SwiftUI

extension PullRequestChecks {
    /// In colour in both themes: it is the only place that says whether CI passed or is still running.
    func color(in palette: IslandPalette) -> Color {
        switch self {
        case .passing: Color(palette.green)
        case .failing: Color(palette.red)
        case .running: Color(palette.amber)
        case .unknown: Color(palette.neutral)
        }
    }
}
