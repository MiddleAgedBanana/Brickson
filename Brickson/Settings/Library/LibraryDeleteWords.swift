import Foundation

/// Words for what a delete did, shown on its question and on the screen
/// above what was deleted. A phrase's are the same for every phrase: the
/// question above them names it, and the category's screen reserves one
/// sentence for them, not one for each of its phrases (docs/DECISIONS.md,
/// "Large libraries stay responsive").
enum LibraryDeleteWords {
    static var deletedPhrase: String {
        String(localized: "Deleted the phrase.")
    }

    static func deleted(category name: String) -> String {
        String(localized: "Deleted “\(name)” and every phrase in it.")
    }

    /// What deleting `item` says, and where the screen above says it too:
    /// a category's on the Library, a phrase's on its category's screen.
    /// Read from `library`: once the delete saved, the library its plan
    /// was made from, so the words name the item as the delete's turn
    /// found it, after any rename asked before it that had not answered
    /// as Delete for Good was chosen; before that, the library as last
    /// read, to make room for the line. Nil where `library` does not hold
    /// the item.
    static func line(deleting item: LibraryItem, in library: LibrarySnapshot) -> (words: String, place: LibraryModel.LinePlace)? {
        switch item {
        case .phrase(let id):
            guard let location = library.location(ofPhrase: id) else { return nil }
            return (deletedPhrase, .category(library.categories[location.category].id))
        case .category(let id):
            guard let category = library.categories.first(where: { $0.id == id }) else { return nil }
            return (deleted(category: category.name), .library)
        }
    }
}
