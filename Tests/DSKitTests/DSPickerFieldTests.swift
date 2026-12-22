import SwiftUI
import Testing
@testable import DSKit

@Suite("Picker field")
struct DSPickerFieldTests {
    /// It used to be "Not selected", in English whatever the language of the app.
    @Test func withNothingChosenVoiceOverReadsThePlaceholder() {
        #expect(DSPickerFieldLogic.spokenValue(selected: nil, placeholder: "Selecione", hasTitle: true) == "Selecione")
    }

    @Test func theChosenOptionIsRead() {
        #expect(DSPickerFieldLogic.spokenValue(selected: "Casa", placeholder: "Selecione", hasTitle: true) == "Casa")
        #expect(DSPickerFieldLogic.spokenValue(selected: "RJ", placeholder: "UF", hasTitle: false) == "RJ")
    }

    /// The placeholder is already the label.
    @Test func withNoTitleThePlaceholderIsNotSaidTwice() {
        #expect(DSPickerFieldLogic.spokenValue(selected: nil, placeholder: "UF", hasTitle: false) == "")
    }
}
