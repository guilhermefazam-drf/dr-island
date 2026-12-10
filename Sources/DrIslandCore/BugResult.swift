import Foundation

/// The numbers behind the bugs chart.
public struct BugResult: Equatable, Sendable {
    public var weeks: [BugWeek]
    /// Bugs still open now.
    public var openNow: Int
    /// Median days from opening to resolution, over the bugs resolved in the weeks shown.
    public var medianDaysToResolve: Double?

    public init(weeks: [BugWeek], openNow: Int, medianDaysToResolve: Double?) {
        self.weeks = weeks; self.openNow = openNow; self.medianDaysToResolve = medianDaysToResolve
    }
}
