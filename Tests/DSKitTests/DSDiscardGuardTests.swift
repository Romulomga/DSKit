import SwiftUI
import Testing
@testable import DSKit

@Suite("Discard guard")
struct DSDiscardGuardTests {
    @Test func nothingChangedBeforeTheOpeningSnapshot() {
        #expect(!DSDiscardGuardLogic.hasChanges(pristine: nil, current: "Ana"))
    }

    @Test func sameSnapshotHasNoChanges() {
        #expect(!DSDiscardGuardLogic.hasChanges(pristine: ["Ana", "11"], current: ["Ana", "11"]))
    }

    @Test func differentSnapshotHasChanges() {
        #expect(DSDiscardGuardLogic.hasChanges(pristine: ["Ana", "11"], current: ["Ana", "12"]))
    }

    @Test func typingBackTheOriginalClearsTheChange() {
        let pristine = "Ana"
        var current = "Ana B"

        #expect(DSDiscardGuardLogic.hasChanges(pristine: pristine, current: current))

        current = "Ana"

        #expect(!DSDiscardGuardLogic.hasChanges(pristine: pristine, current: current))
    }

    @Test func dialogButtonsHaveDistinctIdentifiers() {
        let identifiers = [
            DSAccessibilityID.discardConfirm,
            DSAccessibilityID.discardKeepEditing,
            DSAccessibilityID.discardBack
        ]

        #expect(Set(identifiers).count == identifiers.count)
    }

    @Test(arguments: ["Discard changes?", "Discard", "Keep editing", "Back"])
    func stringsComeInEveryLanguage(key: String) {
        for language in DSKitLocalization.languages {
            #expect(DSKitLocalization.translation(of: key, in: language) != nil, "\(key) in \(language)")
        }
    }

    @Test func brazilianPortugueseWording() {
        #expect(DSKitLocalization.translation(of: "Discard changes?", in: "pt-BR") == "Descartar as alterações?")
        #expect(DSKitLocalization.translation(of: "Discard", in: "pt-BR") == "Descartar")
        #expect(DSKitLocalization.translation(of: "Keep editing", in: "pt-BR") == "Continuar editando")
    }

    /// The defaults of `keepEditingLabel` and `backLabel` are resolved in the
    /// package's bundle before they become a key, whatever the device language.
    @Test(arguments: ["Keep editing", "Back"])
    func defaultLabelResolvesInThePackageBundle(key: String) {
        let resolved = String(localized: String.LocalizationValue(key), bundle: .dsKit)

        #expect(DSKitLocalization.wordings(of: key).contains(resolved))
    }

    @MainActor
    @Test func labelsAreOptionalAtEveryCallSite() {
        let flag = Binding.constant(false)

        _ = Color.clear.dsDiscardGuard("Ana", cancelRequested: flag) {}
        _ = Color.clear.dsDiscardGuard("Ana", cancelRequested: flag, keepEditingLabel: "Continue") {}

        _ = Color.clear.dsDiscardGuard(hasChanges: true, cancelRequested: flag) {}
        _ = Color.clear.dsDiscardGuard(hasChanges: true, cancelRequested: flag, discardLabel: "Drop", keepEditingLabel: "Continue", presentation: .alert) {}

        _ = Color.clear.dsBackDiscardGuard(hasChanges: true)
        _ = Color.clear.dsBackDiscardGuard(hasChanges: true, keepEditingLabel: "Continue", backLabel: "Previous")
        _ = Color.clear.dsBackDiscardGuard(hasChanges: true, backTint: .white)

        _ = Color.clear.dsDiscardConfirmation(isPresented: flag) {}
        _ = Color.clear.dsDiscardConfirmation(isPresented: flag, keepEditingLabel: LocalizedStringKey("Continue")) {}
    }

    /// A bar has the accent color of the app: a chevron of the same color can't be seen there.
    @MainActor
    @Test func theBackButtonHasItsOwnColorWhenItIsGivenOne() throws {
        let accent = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        let inherited = DSGuardBackButton(label: "Back", tint: nil) {}.tint(Color(uiColor: accent))
        let own = DSGuardBackButton(label: "Back", tint: Color(red: 0, green: 0, blue: 1)) {}.tint(Color(uiColor: accent))

        #expect(try paint(of: inherited) == [255, 0, 0])
        #expect(try paint(of: own) == [0, 0, 255])
    }

    /// The color of the most opaque pixel of the view.
    @MainActor
    private func paint(of view: some View) throws -> [UInt8] {
        let renderer = ImageRenderer(content: view.font(.system(size: 60, weight: .black)).padding())
        let image = try #require(renderer.cgImage)
        let (width, height) = (image.width, image.height)
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let context = try #require(CGContext(
            data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let darkest = try #require(stride(from: 0, to: pixels.count, by: 4).max { pixels[$0 + 3] < pixels[$1 + 3] })
        return Array(pixels[darkest..<darkest + 3])
    }
}
