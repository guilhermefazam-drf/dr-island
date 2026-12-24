import DrIslandCore
import SwiftUI

/// The system's caption styles at the user's text size (on the Mac they are a fixed 10 pt, whatever the system's settings).
extension IslandMetrics {
    var caption: Font { .system(size: type(10)) }
    var caption2: Font { .system(size: type(10), weight: .medium) }
}
