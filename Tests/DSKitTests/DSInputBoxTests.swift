import SwiftUI
import Testing
@testable import DSKit

@Suite("Input box")
@MainActor
struct DSInputBoxTests {
    /// The symbol grows with Dynamic Type, and faster than `ScaledMetric` at the largest sizes: the magnifier of a search
    /// field ran over its text. The column is at least as wide as the symbol, up to a point for the rounding.
    @Test(arguments: [DynamicTypeSize.large, .xxxLarge, .accessibility5])
    func theLeadingIconStaysInItsColumn(size: DynamicTypeSize) {
        let icon = Image(systemName: "magnifyingglass")
        let content = Color.clear.frame(width: 10, height: 10)

        let withIcon = width(of: DSInputBox(leadingIcon: icon) { content }, size)
        let withoutIcon = width(of: DSInputBox { content }, size)
        let glyph = width(of: icon.font(DSTypography.body()), size)

        let column = withIcon - withoutIcon - DSSpacing.sm
        #expect((glyph - column) / 2 < 1)
    }

    /// An asset icon does not follow the text: at the smallest sizes the column keeps its width.
    @Test func atTheSmallestSizeTheColumnKeepsItsWidth() {
        let content = Color.clear.frame(width: 10, height: 10)

        let withIcon = width(of: DSInputBox(leadingIcon: Image(systemName: "lock")) { content }, .xSmall)
        let withoutIcon = width(of: DSInputBox { content }, .xSmall)

        #expect(withIcon - withoutIcon - DSSpacing.sm == DSInputMetrics.iconWidth)
    }

    private func width(of view: some View, _ size: DynamicTypeSize) -> CGFloat {
        let host = UIHostingController(rootView: view.fixedSize().dynamicTypeSize(size))
        return host.sizeThatFits(in: CGSize(width: 1000, height: 1000)).width
    }
}
