import Foundation

/// The words in one of the Library's editors (Edit Phrase, New Phrase,
/// Rename Category and New Category): the field's `MessageComposer`, and
/// the words Save compares it with. Plain logic, tested without a screen.
///
/// Save is dimmed until the field differs from what it first showed, not
/// from the words as stored. The composer shows a stored line break as a
/// space, and a phrase restored from a backup can hold one, so compared
/// with the stored words such an editor opened with Save on: a held look
/// resting on Save would rewrite the person's words with nothing typed.
/// The chain sweeps take Save to change nothing until the words are edited
/// (`LibraryChains`; AGENTS.md, invariant 10).
///
/// Save is dimmed, too, from the moment it is chosen until its save
/// answers (`isSaving`), which on a large library includes working out,
/// away from the main thread, whether the words share a name: a repeat of
/// Save, or Return, then shows that it does nothing (docs/DECISIONS.md,
/// "Large libraries stay responsive").
nonisolated struct LibraryEditorWords: Equatable, Sendable {
    var composer: MessageComposer
    /// The words as the field first showed them, trimmed as the library
    /// keeps them; empty for a new phrase or category.
    let shown: String
    /// A save of these words is under way.
    var isSaving = false

    init(restoring stored: String = "", lengthLimit: MessageComposer.LengthLimit = .trimmedPhrase) {
        composer = MessageComposer(restoring: stored, lengthLimit: lengthLimit)
        shown = LibraryText.trimmed(composer.text)
    }

    static func categoryName(restoring stored: String = "") -> Self {
        Self(restoring: stored, lengthLimit: .trimmedName(maximumScalars: LibraryRules.maximumCategoryNameScalars))
    }

    /// Words that differ from what the field first showed, are not blank,
    /// and are not being saved.
    var canSave: Bool {
        !isSaving && !LibraryText.isBlank(composer.text) && LibraryText.trimmed(composer.text) != shown
    }
}
