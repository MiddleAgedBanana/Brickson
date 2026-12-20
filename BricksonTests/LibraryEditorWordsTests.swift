import Testing
@testable import Brickson

/// When the Library's editors offer Save (`LibraryEditorWords`). Each test
/// names the change that would make it fail.
struct LibraryEditorWordsTests {
    /// A phrase restored from a backup can hold a line break, which the
    /// field shows as a space. Fails if Save compares the field with the
    /// stored words instead of what the field first showed: the editor
    /// then opens with Save on, and a held look on it rewrites the words
    /// with nothing typed.
    @Test(arguments: ["Please\nhelp.", "Line one\r\nline two", "Water\u{2028}now", "  Tea\n"])
    func anEditorOpenedOnALineBreakSavesOnlyOnceEdited(stored: String) {
        var words = LibraryEditorWords(restoring: stored)
        #expect(!words.canSave)
        _ = words.composer.apply(.propose(words.composer.text + " please"))
        #expect(words.canSave)
    }

    /// Fails if typing back exactly what the field showed leaves Save on,
    /// or if words that differ only in the spaces around them count as a
    /// change, which the library trims away.
    @Test func wordsBackAsTheyWereDimSave() {
        var words = LibraryEditorWords(restoring: "I'm thirsty")
        _ = words.composer.apply(.propose("I'm thirsty now"))
        #expect(words.canSave)
        _ = words.composer.apply(.propose("I'm thirsty"))
        #expect(!words.canSave)
        _ = words.composer.apply(.propose(" I'm thirsty "))
        #expect(!words.canSave)
    }

    /// Save is dimmed from the moment it is chosen until its save answers,
    /// so a repeat of it shows that it does nothing. Fails if Save stays on
    /// while it saves, even with more words typed meanwhile, or stays dim
    /// once the save has answered with words typed meanwhile still to save.
    @Test func saveDimsWhileItSaves() {
        var words = LibraryEditorWords(restoring: "I'm thirsty")
        _ = words.composer.apply(.propose("I'm thirsty now"))
        #expect(words.canSave)
        words.isSaving = true
        #expect(!words.canSave)
        _ = words.composer.apply(.propose("I'm thirsty now, please"))
        #expect(!words.canSave)
        words.isSaving = false
        #expect(words.canSave)
    }

    /// Fails if words emptied, or left as spaces, can be saved: the library
    /// refuses them, so Save stays dimmed.
    @Test func emptiedWordsDimSave() {
        var words = LibraryEditorWords(restoring: "I'm thirsty")
        _ = words.composer.apply(.propose(""))
        #expect(!words.canSave)
        _ = words.composer.apply(.propose("   "))
        #expect(!words.canSave)
    }

    /// The phrase field accepts its full limit with spaces to be trimmed
    /// on Save. Home's typed-message limit still counts the whole field.
    @Test func onlyThePhraseEditorIgnoresSurroundingSpacesAtTheLimit() {
        let text = String(repeating: "a", count: MessageComposer.maximumLength)
        var words = LibraryEditorWords()
        #expect(!words.composer.apply(.propose(" " + text + " ")).reachedLimit)
        #expect(words.canSave)
        #expect(words.composer.text == " " + text + " ")
        #expect(words.composer.apply(.propose(text + "x")).reachedLimit)

        var draft = MessageComposer()
        #expect(draft.apply(.propose(text + " ")).reachedLimit)
    }

    /// Joined scalars count toward the font-measurement limit. Whitespace
    /// the editor will trim does not reduce the usable name length.
    @Test func categoryEditorCountsScalarsOfTheStoredName() {
        let atLimit = String(repeating: "e\u{301}", count: LibraryRules.maximumCategoryNameScalars / 2)
        var words = LibraryEditorWords.categoryName()
        #expect(!words.composer.apply(.propose(" " + atLimit + " ")).reachedLimit)
        #expect(words.canSave)
        #expect(words.composer.apply(.propose(atLimit + "x")).reachedLimit)
    }

    /// A paste with a large amount of surrounding whitespace can save the
    /// words, and the field only has to lay out the part that will be saved.
    @Test func excessWhitespaceDoesNotFillTheEditorField() {
        let text = "Tea"
        var words = LibraryEditorWords()
        let edit = words.composer.apply(.propose(text + String(repeating: " ", count: MessageComposer.maximumUTF8Bytes)))
        #expect(!edit.reachedLimit)
        #expect(edit.fieldNeedsUpdate)
        #expect(words.composer.text == text)
    }

    /// Fails if a new phrase or category can be saved blank, or cannot be
    /// saved once words are typed.
    @Test func aNewEditorSavesOnlyWords() {
        var words = LibraryEditorWords()
        #expect(words.shown.isEmpty)
        #expect(!words.canSave)
        _ = words.composer.apply(.propose("   "))
        #expect(!words.canSave)
        _ = words.composer.apply(.propose("Music"))
        #expect(words.canSave)
    }
}
