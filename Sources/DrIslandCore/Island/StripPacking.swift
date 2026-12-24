import CoreGraphics

/// How the open strip (the island off-centre) shares its cards out: in reading order, stacked in as few columns as the
/// height allows, and those as even as they can be, so a short card does not leave a whole column empty under it.
public enum StripPacking {
    /// The cards' indices, column by column. A card taller than `limit` gets a column of its own (it scrolls there).
    public static func columns(heights: [CGFloat], limit: CGFloat, spacing: CGFloat) -> [[Int]] {
        let fewest = filled(heights, limit: limit, spacing: spacing)
        guard fewest.count > 1 else { return fewest }
        // The even split is the lowest limit that needs no more columns; it is the height of some run of cards.
        var runs: Set<CGFloat> = []
        for first in heights.indices {
            var height = -spacing
            for index in first..<heights.count {
                height += spacing + heights[index]
                if height < limit { runs.insert(height) }
            }
        }
        for height in runs.sorted() {
            let columns = filled(heights, limit: height, spacing: spacing)
            if columns.count == fewest.count { return columns }
        }
        return fewest
    }

    private static func filled(_ heights: [CGFloat], limit: CGFloat, spacing: CGFloat) -> [[Int]] {
        var columns: [[Int]] = [], height: CGFloat = 0
        for (index, card) in heights.enumerated() {
            if !columns.isEmpty, height + spacing + card <= limit {
                columns[columns.count - 1].append(index)
                height += spacing + card
            } else {
                columns.append([index])
                height = card
            }
        }
        return columns
    }
}
