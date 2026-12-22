import SwiftUI

/// The outline of the chips: a capsule while the text has one line. With more, the corners stop at the curve of one line,
/// because a capsule that tall would cut through the letters at its corners.
struct DSChipShape: InsettableShape {
    /// Of a chip's `subheadline`, at the standard Dynamic Type size.
    static let lineHeight: CGFloat = 20

    let verticalPadding: CGFloat
    let lineHeight: CGFloat
    private var inset: CGFloat = 0

    init(verticalPadding: CGFloat, lineHeight: CGFloat) {
        self.verticalPadding = verticalPadding
        self.lineHeight = lineHeight
    }

    func path(in rect: CGRect) -> Path {
        // A radius over half the height is that half: up to one line this is the capsule itself.
        let radius = min(verticalPadding + lineHeight / 2, min(rect.width, rect.height) / 2)
        return RoundedRectangle(cornerRadius: radius, style: .continuous).inset(by: inset).path(in: rect)
    }

    func inset(by amount: CGFloat) -> DSChipShape {
        var shape = self
        shape.inset += amount
        return shape
    }
}
