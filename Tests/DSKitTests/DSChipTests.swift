import SwiftUI
import Testing
@testable import DSKit

@Suite("Chip")
@MainActor
struct DSChipTests {
    // MARK: - Fill at rest

    @Test func onTheCanvasTheChipIsASurfaceOfThatLevel() {
        #expect(DSChip.restingFill(level: 0) == Color.surface)
        #expect(DSChip.restingFill(level: 1) == Color.surfaceElevated)
    }

    /// A card on the grouped canvas is `surfaceElevated`, and so was the chip inside it: no outline, no shape.
    @Test(arguments: [2, 3]) func insideACardOfTheGroupedCanvasTheChipIsNotTheColorOfTheCard(level: Int) {
        #expect(DSChip.restingFill(level: level) == Color.surface)
    }

    // MARK: - Outline

    /// The corner of the text is where the curve of the outline comes closest to a letter.
    @Test(arguments: [2, 3, 4]) func theOutlineOfAChipWithSeveralLinesStaysOutOfTheText(lines: Int) {
        let chip = DSChipShape(verticalPadding: DSChip.verticalPadding, lineHeight: 20)
        let box = CGRect(x: 0, y: 0, width: 338, height: DSChip.verticalPadding * 2 + 20 * CGFloat(lines))

        #expect(chip.path(in: box).contains(CGPoint(x: DSSpacing.md, y: DSChip.verticalPadding)))
    }

    @Test(arguments: [2, 3, 4]) func theOutlineOfAnOptionChipWithSeveralLinesStaysOutOfTheText(lines: Int) {
        let chip = DSChipShape(verticalPadding: DSSpacing.sm, lineHeight: 20)
        let box = CGRect(x: 0, y: 0, width: 338, height: DSSpacing.sm * 2 + 20 * CGFloat(lines))

        #expect(chip.path(in: box).contains(CGPoint(x: DSSpacing.md, y: DSSpacing.sm)))
    }

    /// Up to one line nothing changes. A custom family may have shorter lines than the system's.
    @Test(arguments: [17.7, 20]) func withOneLineItIsACapsule(lineHeight: CGFloat) {
        let chip = DSChipShape(verticalPadding: DSChip.verticalPadding, lineHeight: 20)
        let box = CGRect(x: 0, y: 0, width: 120, height: DSChip.verticalPadding * 2 + lineHeight)

        #expect(chip.path(in: box) == Capsule().path(in: box))
    }

    @Test func theBorderFollowsTheSameShape() {
        let chip = DSChipShape(verticalPadding: DSChip.verticalPadding, lineHeight: 20)
        let box = CGRect(x: 0, y: 0, width: 338, height: 88)

        #expect(chip.inset(by: 2).path(in: box).boundingRect == box.insetBy(dx: 2, dy: 2))
    }
}
