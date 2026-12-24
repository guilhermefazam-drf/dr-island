import DrIslandCore
import SwiftUI

extension UnevenRoundedRectangle {
    /// The closed island's silhouette at an edge of the screen (nil = the top centre): square where it touches the edge,
    /// round elsewhere. Round all over at the bottom, where it floats above the Dock, and while it is held in the air;
    /// the corners animate from one to the other.
    static func island(at edge: IslandPlacement.Edge?, floating: Bool, radius: CGFloat = 10) -> UnevenRoundedRectangle {
        let round = floating || edge == .bottom, top = edge == .top || edge == nil
        return UnevenRoundedRectangle(
            topLeadingRadius: round || !(top || edge == .left) ? radius : 0,
            bottomLeadingRadius: round || edge != .left ? radius : 0,
            bottomTrailingRadius: round || edge != .right ? radius : 0,
            topTrailingRadius: round || !(top || edge == .right) ? radius : 0, style: .continuous)
    }
}
