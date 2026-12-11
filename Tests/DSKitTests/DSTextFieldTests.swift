import SwiftUI
import Testing
@testable import DSKit

@Suite("Text field")
@MainActor
struct DSTextFieldTests {
    private final class Box {
        var text: String
        var cleared = 0
        init(_ text: String) { self.text = text }
    }

    private func binding(_ box: Box) -> Binding<String> {
        Binding(get: { box.text }, set: { box.text = $0 })
    }

    @Test func theClearButtonEmptiesTheTextAndTellsTheCaller() {
        let box = Box("Rua das Flores")
        let field = DSTextField(text: binding(box), showsClearButton: true, onClear: { box.cleared += 1 })

        field.clear()

        #expect(box.text == "")
        #expect(box.cleared == 1)
    }

    @Test func withoutOnClearTheClearButtonStillEmptiesTheText() {
        let box = Box("Rua das Flores")
        let field = DSTextField(text: binding(box), showsClearButton: true)

        field.clear()

        #expect(box.text == "")
        #expect(box.cleared == 0)
    }
}
