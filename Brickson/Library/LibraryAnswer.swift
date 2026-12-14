import Foundation

/// What a question's last choice came to, and how many of its choices have
/// answered, so its result line says each answer once as it comes, even one
/// that reads as the one before (`LibraryResultLine`). Two moves in a row
/// both read "Moved.": compared by its words alone, the second would change
/// nothing SwiftUI can see, and VoiceOver would hear nothing of it. Pure, so
/// the unit tests and any platform can check it.
nonisolated struct LibraryAnswer: Equatable, Sendable {
    /// The words the line shows; nil until a choice has answered.
    private(set) var words: String?
    /// How many choices have answered; 0 for words shown without counting,
    /// on lines whose answers never repeat.
    private(set) var count = 0

    /// Words shown without counting: the line says them as they change.
    init(words: String? = nil) {
        self.words = words
    }

    /// A choice has answered with `words`.
    mutating func answer(_ words: String) {
        self.words = words
        count += 1
    }
}
