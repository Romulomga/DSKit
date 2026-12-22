import SwiftUI
import UIKit

/// How the discard question is shown.
public enum DSDiscardPresentation: Sendable {
    /// A centered `alert` with both answers, the default. It covers the
    /// screen, so nothing behind it takes a touch while the question is up.
    case alert

    /// `confirmationDialog`. iOS 26 draws it as a popover anchored to the
    /// modified view that shows only the discard button: keeping the edit
    /// means tapping outside, with nothing saying so. Only for a screen where
    /// that is acceptable.
    case dialog
}

public extension DSAccessibilityID {
    static let discardConfirm = "ds_discard_confirm"
    static let discardKeepEditing = "ds_discard_keep_editing"
    static let discardBack = "ds_discard_back"
}

enum DSDiscardGuardLogic {
    /// Nothing counts as changed until the opening snapshot was taken.
    static func hasChanges<Snapshot: Equatable>(pristine: Snapshot?, current: Snapshot) -> Bool {
        guard let pristine else { return false }

        return pristine != current
    }
}

// MARK: - Question

private struct DSDiscardConfirmationModifier: ViewModifier {
    @Binding var isPresented: Bool
    let title: LocalizedStringKey
    let message: LocalizedStringKey?
    let discardLabel: LocalizedStringKey
    let keepEditingLabel: LocalizedStringKey
    let presentation: DSDiscardPresentation
    let onDiscard: () -> Void

    func body(content: Content) -> some View {
        question(over: content)
            // The keyboard stayed up behind the question and kept typing into
            // the field: a tap meant for "outside" changed the value the
            // question was about.
            .onChange(of: isPresented) { _, presented in
                if presented {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }
    }

    @ViewBuilder
    private func question(over content: Content) -> some View {
        switch presentation {
        case .dialog:
            content.confirmationDialog(title, isPresented: $isPresented, titleVisibility: .visible) {
                actions
            } message: {
                messageText
            }

        case .alert:
            content.alert(title, isPresented: $isPresented) {
                actions
            } message: {
                messageText
            }
        }
    }

    @ViewBuilder
    private var actions: some View {
        Button(role: .destructive, action: onDiscard) {
            Text(discardLabel)
        }
        .accessibilityIdentifier(DSAccessibilityID.discardConfirm)

        Button(role: .cancel) {
        } label: {
            Text(keepEditingLabel)
        }
        .accessibilityIdentifier(DSAccessibilityID.discardKeepEditing)
    }

    @ViewBuilder
    private var messageText: some View {
        if let message {
            Text(message)
        }
    }
}

// MARK: - Sheet guard

private struct DSDiscardGuardModifier: ViewModifier {
    let hasChanges: Bool
    @Binding var cancelRequested: Bool
    let title: LocalizedStringKey
    let message: LocalizedStringKey?
    let discardLabel: LocalizedStringKey
    let keepEditingLabel: LocalizedStringKey
    let presentation: DSDiscardPresentation
    let onDiscard: () -> Void

    @State private var showsConfirmation = false

    func body(content: Content) -> some View {
        content
            .interactiveDismissDisabled(hasChanges)
            .onChange(of: cancelRequested) { _, requested in
                guard requested else { return }

                cancelRequested = false

                if hasChanges {
                    showsConfirmation = true
                } else {
                    onDiscard()
                }
            }
            .modifier(
                DSDiscardConfirmationModifier(
                    isPresented: $showsConfirmation,
                    title: title,
                    message: message,
                    discardLabel: discardLabel,
                    keepEditingLabel: keepEditingLabel,
                    presentation: presentation,
                    onDiscard: onDiscard
                )
            )
    }
}

private struct DSSnapshotDiscardGuardModifier<Snapshot: Equatable>: ViewModifier {
    let snapshot: Snapshot
    @Binding var cancelRequested: Bool
    let title: LocalizedStringKey
    let message: LocalizedStringKey?
    let discardLabel: LocalizedStringKey
    let keepEditingLabel: LocalizedStringKey
    let presentation: DSDiscardPresentation
    let onDiscard: () -> Void

    @State private var pristine: Snapshot?
    @State private var isArmed = false

    func body(content: Content) -> some View {
        content
            // The task runs after the form's own `onAppear`, which may still
            // fill in starting values. It only arms: `onChange` then reads the
            // snapshot of the current render, not the one the task captured.
            .task {
                isArmed = true
            }
            .onChange(of: isArmed) {
                if pristine == nil {
                    pristine = snapshot
                }
            }
            .modifier(
                DSDiscardGuardModifier(
                    hasChanges: DSDiscardGuardLogic.hasChanges(pristine: pristine, current: snapshot),
                    cancelRequested: $cancelRequested,
                    title: title,
                    message: message,
                    discardLabel: discardLabel,
                    keepEditingLabel: keepEditingLabel,
                    presentation: presentation,
                    onDiscard: onDiscard
                )
            )
    }
}

// MARK: - Pushed screen guard

/// The guard's own back button. The system paints a bar button with the tint around it; `tint` is for a bar where that color does
/// not show.
struct DSGuardBackButton: View {
    let label: LocalizedStringKey
    let tint: Color?
    let action: () -> Void

    var body: some View {
        if let tint {
            button.tint(tint)
        } else {
            button
        }
    }

    private var button: some View {
        Button(action: action) {
            Image(systemName: "chevron.backward")
        }
        .accessibilityLabel(Text(label))
        .accessibilityIdentifier(DSAccessibilityID.discardBack)
    }
}

private struct DSBackDiscardGuardModifier: ViewModifier {
    let hasChanges: Bool
    let title: LocalizedStringKey
    let message: LocalizedStringKey?
    let discardLabel: LocalizedStringKey
    let keepEditingLabel: LocalizedStringKey
    let backLabel: LocalizedStringKey
    let backTint: Color?
    let presentation: DSDiscardPresentation
    let onDiscard: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPresented) private var isPresented
    @State private var showsConfirmation = false

    /// At the root of a stack there is nowhere to go back to.
    private var isGuarding: Bool { isPresented && hasChanges }

    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden(isGuarding)
            .toolbar {
                if isGuarding {
                    ToolbarItem(placement: .topBarLeading) {
                        DSGuardBackButton(label: backLabel, tint: backTint) { showsConfirmation = true }
                    }
                }
            }
            .modifier(
                DSDiscardConfirmationModifier(
                    isPresented: $showsConfirmation,
                    title: title,
                    message: message,
                    discardLabel: discardLabel,
                    keepEditingLabel: keepEditingLabel,
                    presentation: presentation,
                    onDiscard: {
                        if let onDiscard {
                            onDiscard()
                        } else {
                            dismiss()
                        }
                    }
                )
            )
    }
}

// MARK: - API

public extension View {
    /// Guards an editing sheet against losing what was typed. The guard keeps
    /// the `snapshot` from when the sheet opened and compares it with the
    /// current one: unchanged, a cancel request calls `onDiscard` right away;
    /// changed, it asks first, and the swipe that closes the sheet is disabled.
    ///
    /// Wire the Cancel button to `cancelRequested = true`. `snapshot` must
    /// change whenever an editable field does.
    ///
    /// The texts default to the package's own translations. An app with
    /// languages the package lacks passes its own `title`, `discardLabel` and
    /// `keepEditingLabel`: a key given here is looked up in the app's catalog.
    ///
    /// ```swift
    /// @State private var cancelRequested = false
    ///
    /// Form { ... }
    ///     .toolbar {
    ///         ToolbarItem(placement: .cancellationAction) {
    ///             Button("Cancel") { cancelRequested = true }
    ///         }
    ///     }
    ///     .dsDiscardGuard([name, phone, notes], cancelRequested: $cancelRequested) { dismiss() }
    /// ```
    func dsDiscardGuard<Snapshot: Equatable>(
        _ snapshot: Snapshot,
        cancelRequested: Binding<Bool>,
        title: LocalizedStringKey = LocalizedStringKey(String(localized: "Discard changes?", bundle: .dsKit)),
        message: LocalizedStringKey? = nil,
        discardLabel: LocalizedStringKey = LocalizedStringKey(String(localized: "Discard", bundle: .dsKit)),
        keepEditingLabel: LocalizedStringKey = LocalizedStringKey(String(localized: "Keep editing", bundle: .dsKit)),
        presentation: DSDiscardPresentation = .alert,
        onDiscard: @escaping () -> Void
    ) -> some View {
        modifier(
            DSSnapshotDiscardGuardModifier(
                snapshot: snapshot,
                cancelRequested: cancelRequested,
                title: title,
                message: message,
                discardLabel: discardLabel,
                keepEditingLabel: keepEditingLabel,
                presentation: presentation,
                onDiscard: onDiscard
            )
        )
    }

    /// The same guard for a screen that already knows whether it changed
    /// (a model with its own `hasChanges`).
    func dsDiscardGuard(
        hasChanges: Bool,
        cancelRequested: Binding<Bool>,
        title: LocalizedStringKey = LocalizedStringKey(String(localized: "Discard changes?", bundle: .dsKit)),
        message: LocalizedStringKey? = nil,
        discardLabel: LocalizedStringKey = LocalizedStringKey(String(localized: "Discard", bundle: .dsKit)),
        keepEditingLabel: LocalizedStringKey = LocalizedStringKey(String(localized: "Keep editing", bundle: .dsKit)),
        presentation: DSDiscardPresentation = .alert,
        onDiscard: @escaping () -> Void
    ) -> some View {
        modifier(
            DSDiscardGuardModifier(
                hasChanges: hasChanges,
                cancelRequested: cancelRequested,
                title: title,
                message: message,
                discardLabel: discardLabel,
                keepEditingLabel: keepEditingLabel,
                presentation: presentation,
                onDiscard: onDiscard
            )
        )
    }

    /// Guards a pushed screen: while `hasChanges` is true the system back
    /// button (and its swipe) gives way to one that asks first. Discarding
    /// pops the screen unless `onDiscard` says otherwise. `backLabel` is what
    /// VoiceOver reads for that button. `backTint` is its color on a bar
    /// painted with the accent color, where the tint around it would not show
    /// (a tint put around the screen would paint the answers of the question).
    func dsBackDiscardGuard(
        hasChanges: Bool,
        title: LocalizedStringKey = LocalizedStringKey(String(localized: "Discard changes?", bundle: .dsKit)),
        message: LocalizedStringKey? = nil,
        discardLabel: LocalizedStringKey = LocalizedStringKey(String(localized: "Discard", bundle: .dsKit)),
        keepEditingLabel: LocalizedStringKey = LocalizedStringKey(String(localized: "Keep editing", bundle: .dsKit)),
        backLabel: LocalizedStringKey = LocalizedStringKey(String(localized: "Back", bundle: .dsKit)),
        backTint: Color? = nil,
        presentation: DSDiscardPresentation = .alert,
        onDiscard: (() -> Void)? = nil
    ) -> some View {
        modifier(
            DSBackDiscardGuardModifier(
                hasChanges: hasChanges,
                title: title,
                message: message,
                discardLabel: discardLabel,
                keepEditingLabel: keepEditingLabel,
                backLabel: backLabel,
                backTint: backTint,
                presentation: presentation,
                onDiscard: onDiscard
            )
        )
    }

    /// Only the question, for a screen that decides by itself when to ask.
    func dsDiscardConfirmation(
        isPresented: Binding<Bool>,
        title: LocalizedStringKey = LocalizedStringKey(String(localized: "Discard changes?", bundle: .dsKit)),
        message: LocalizedStringKey? = nil,
        discardLabel: LocalizedStringKey = LocalizedStringKey(String(localized: "Discard", bundle: .dsKit)),
        keepEditingLabel: LocalizedStringKey = LocalizedStringKey(String(localized: "Keep editing", bundle: .dsKit)),
        presentation: DSDiscardPresentation = .alert,
        onDiscard: @escaping () -> Void
    ) -> some View {
        modifier(
            DSDiscardConfirmationModifier(
                isPresented: isPresented,
                title: title,
                message: message,
                discardLabel: discardLabel,
                keepEditingLabel: keepEditingLabel,
                presentation: presentation,
                onDiscard: onDiscard
            )
        )
    }
}

#if DEBUG
private struct DSDiscardGuardPreviewHost: View {
    @State private var showsEditor = false

    var body: some View {
        DSPrimaryButton("Edit client") {
            showsEditor = true
        }
        .padding(DSSpacing.lg)
        .sheet(isPresented: $showsEditor) {
            DSDiscardGuardPreviewEditor()
        }
    }
}

private struct DSDiscardGuardPreviewEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = "Ana Souza"
    @State private var cancelRequested = false

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
            }
            .navigationTitle("Client")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        cancelRequested = true
                    }
                }
            }
            .dsDiscardGuard(name, cancelRequested: $cancelRequested) {
                dismiss()
            }
        }
    }
}

#Preview("Discard guard") {
    DSDiscardGuardPreviewHost()
}
#endif
