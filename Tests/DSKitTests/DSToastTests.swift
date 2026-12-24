import SwiftUI
import Testing
@testable import DSKit

/// The time of a notice on screen, measured on a real window: a notice is only worth something if it can be read.
@Suite("Toast", .serialized)
@MainActor
struct DSToastTests {
    private static let duration = 0.6
    private static let copied = DSToastMessage("Name copied", style: .success)
    private static let failed = DSToastMessage("It could not be saved", style: .error)

    @Test func aNoticeGoesAwayByItself() async throws {
        let screen = Screen()
        let window = show(screen)
        defer { window.isHidden = true }

        screen.notice = Self.copied

        #expect(await holds(for: 0.3) { screen.notice == Self.copied })
        #expect(await eventually { screen.notice == nil })
    }

    /// "Name copied", then "Value copied": the second went away with the first.
    @Test func aNoticeOverAnotherHasItsOwnTime() async throws {
        let screen = Screen()
        let window = show(screen)
        defer { window.isHidden = true }
        try await drawn(Self.copied, on: screen)

        screen.notice = Self.failed

        #expect(await holds(for: 0.45) { screen.notice == Self.failed }, "the end of the first one took the second")
        #expect(await eventually { screen.notice == nil })
    }

    /// A check that changes the step and says how it went. What is drawn over a bare `switch` is drawn once per case.
    @Test func aNoticeThatArrivesWithAnotherStepStays() async throws {
        let screen = Screen()
        let window = show(screen)
        defer { window.isHidden = true }

        screen.step = 2
        screen.notice = Self.copied

        #expect(await holds(for: 0.45) { screen.notice == Self.copied }, "the notice left with the step that went")
        #expect(await eventually { screen.notice == nil })
    }

    @Test func aNoticeStaysWhenTheStepChangesUnderIt() async throws {
        let screen = Screen()
        let window = show(screen)
        defer { window.isHidden = true }
        try await drawn(Self.copied, on: screen)

        screen.step = 2

        #expect(await holds(for: 0.3) { screen.notice == Self.copied }, "the notice left with the step that went")
        #expect(await eventually { screen.notice == nil })
    }

    /// Back on the screen a minute later, nobody wants to read what happened before leaving it.
    @Test func aNoticeOfAScreenThatWasCoveredIsGoneOnTheReturn() async throws {
        let screen = Screen()
        let window = show(screen)
        defer { window.isHidden = true }
        try await drawn(Self.copied, on: screen)

        screen.path = [1]

        #expect(await eventually { screen.isCovered })
        #expect(await eventually { screen.notice == nil }, "still there, under the screen that came over it")
    }

    /// The time of the first one, taken away early, is not the time of the second.
    @Test func theSameNoticeAgainHasItsOwnTime() async throws {
        let screen = Screen()
        let window = show(screen)
        defer { window.isHidden = true }
        try await drawn(Self.copied, on: screen)
        try #require(await holds(for: 0.3) { screen.notice == Self.copied })
        try await drawn(nil, on: screen)

        screen.notice = Self.copied

        #expect(await holds(for: 0.45) { screen.notice == Self.copied }, "the clock of the first one took the second")
        #expect(await eventually { screen.notice == nil })
    }

    // MARK: - The screen

    @Observable final class Screen {
        var notice: DSToastMessage?
        var step = 1
        var path: [Int] = []
        var isCovered = false
        /// The last notice the screen drew: what a test sets is only there for the user a frame later.
        var drawn: DSToastMessage?
    }

    private struct Host: View {
        @Bindable var screen: Screen

        var body: some View {
            NavigationStack(path: $screen.path) {
                content
                    .dsToast($screen.notice, duration: DSToastTests.duration)
                    .navigationDestination(for: Int.self) { Text(verbatim: "\($0)").onAppear { screen.isCovered = true } }
            }
            .onChange(of: screen.notice, initial: true) { _, notice in screen.drawn = notice }
        }

        @ViewBuilder private var content: some View {
            switch screen.step {
            case 1: Text(verbatim: "One")
            default: Color.gray
            }
        }
    }

    private func show(_ screen: Screen) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = UIHostingController(rootView: Host(screen: screen))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return window
    }

    private func drawn(_ notice: DSToastMessage?, on screen: Screen) async throws {
        screen.notice = notice
        try #require(await eventually { screen.drawn == notice })
        #expect(screen.notice == notice)
    }

    private func holds(for seconds: Double, _ condition: () -> Bool) async -> Bool {
        let end = ContinuousClock.now + .seconds(seconds)
        while ContinuousClock.now < end {
            guard condition() else { return false }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return condition()
    }

    private func eventually(_ condition: () -> Bool) async -> Bool {
        let end = ContinuousClock.now + .seconds(3)
        while ContinuousClock.now < end {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return condition()
    }
}
