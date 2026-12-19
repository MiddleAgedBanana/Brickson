import Foundation

/// A long list in Settings shown a page at a time: a category's phrase
/// rows and the Move question's places, once a category holds more than
/// `LibraryRules.mostEagerRows` (docs/DECISIONS.md, "Long lists show a page
/// at a time"). Each page builds all its rows at once, as every shorter
/// list does, so a screen opens in the same time whatever the category's
/// length, and Apple's Dynamic Type check finds every row where it was. A
/// list of `rowsPerPage` or fewer shows whole, as before. Rows keep their
/// numbers in the whole list, counted from zero. Pure, so the unit tests
/// and any platform can check it.
nonisolated struct LibraryPages: Equatable, Sendable {
    /// How many rows the whole list has.
    let rows: Int
    /// The most rows a page shows.
    let rowsPerPage: Int

    /// - Parameter rowsPerPage: the app's lists use the default; the unit
    ///   tests use small pages to try every case.
    init(rows: Int, rowsPerPage: Int = LibraryRules.mostEagerRows) {
        self.rows = max(rows, 0)
        self.rowsPerPage = max(rowsPerPage, 1)
    }

    /// Whether the list shows a page at a time, with its line and its
    /// Previous and Next rows. A shorter list shows whole, with neither.
    var isPaged: Bool { rows > rowsPerPage }

    /// How many pages the list has: at least one, even when it is empty.
    var count: Int { max(1, (rows + rowsPerPage - 1) / rowsPerPage) }

    /// `page` brought within the list, so a list that shrank while one of
    /// its later pages showed shows its last page.
    func clamped(_ page: Int) -> Int {
        min(max(page, 0), count - 1)
    }

    /// The rows `page` shows, numbered in the whole list.
    func rows(of page: Int) -> Range<Int> {
        let first = clamped(page) * rowsPerPage
        return first..<min(first + rowsPerPage, rows)
    }

    /// The page that shows `row`.
    func page(holding row: Int) -> Int {
        clamped(max(row, 0) / rowsPerPage)
    }

    /// Whether `page` has a page before it, so Previous can turn to it.
    func hasPage(before page: Int) -> Bool {
        clamped(page) > 0
    }

    /// Whether `page` has a page after it, so Next can turn to it.
    func hasPage(after page: Int) -> Bool {
        clamped(page) < count - 1
    }

    /// What the line above the Previous and Next rows says of `page`: its
    /// first and last rows, counted from one, and how many rows the whole
    /// list has.
    func position(of page: Int) -> Position {
        let shown = rows(of: page)
        return Position(first: shown.lowerBound + 1, last: shown.upperBound, total: rows)
    }

    /// The line's widest numbers: every number with as many digits as the
    /// list's length. The line keeps room for them, so it has one height
    /// on every page and the rows under it stay put as the pages turn.
    var widest: Position {
        Position(first: rows, last: rows, total: rows)
    }

    /// The least height a page keeps for everything under its Next row:
    /// its rows, and what follows them on the screen. Previous and Next
    /// sit above the page, so a short last page shortens what lies under
    /// them, and a list scrolled further than its new end allows is pulled
    /// back down, moving both under a resting look or pointer (AGENTS.md,
    /// "Controls keep their frames across every state of a screen"; on
    /// the Mac's simulators, by up to 701 points).
    ///
    /// A Settings screen's list starts `gutter` above its content and ends
    /// `gutter` under it, shows `shown` of it at once with a `gutter`
    /// above and below (`SettingsScreenFrames`), and has `spacing` between
    /// Next and the page. While any of Next shows, the list is scrolled at
    /// most `gutter` past Next's foot; with this much under Next, its end
    /// lets it stay scrolled that far, so a turn keeps every offset at
    /// which Next can be chosen. Every full page is far taller, so only a
    /// short last page gains room, at the screen's end (docs/DECISIONS.md,
    /// "Long lists show a page at a time").
    static func roomUnderTheTurns(shown: CGFloat, gutter: CGFloat, spacing: CGFloat) -> CGFloat {
        max(0, shown + gutter - spacing)
    }

    /// What a paged list's rows are.
    enum Kind: Sendable {
        /// A category's phrases.
        case phrases
        /// The Move question's places.
        case places
    }

    /// The line above Previous and Next for `page`, such as "Phrases 65
    /// through 128 of 500.", or "Phrase 65 of 65." for a page of one row.
    func line(of page: Int, naming kind: Kind) -> String {
        let position = position(of: page)
        return Self.line(position, naming: kind, oneRow: position.isOneRow)
    }

    /// The line with the widest numbers, run from one to another, which
    /// the line keeps room for. Digits are drawn one width
    /// (`monospacedDigit()`), so no page's line is wider.
    func widestLine(naming kind: Kind) -> String {
        Self.line(widest, naming: kind, oneRow: false)
    }

    private static func line(_ position: Position, naming kind: Kind, oneRow: Bool) -> String {
        let (first, last, total) = (position.first, position.last, position.total)
        return switch (kind, oneRow) {
        case (.phrases, false): String(localized: "Phrases \(first) through \(last) of \(total).")
        case (.phrases, true): String(localized: "Phrase \(first) of \(total).")
        case (.places, false): String(localized: "Places \(first) through \(last) of \(total).")
        case (.places, true): String(localized: "Place \(first) of \(total).")
        }
    }

    /// A page's place in the list, as its line says it.
    struct Position: Equatable, Sendable {
        /// The page's first row, counted from one.
        let first: Int
        /// The page's last row, counted from one.
        let last: Int
        /// How many rows the whole list has.
        let total: Int

        /// Whether the page shows one row, which the line names alone
        /// ("Phrase 65 of 65.") rather than as a run from it to itself.
        var isOneRow: Bool { first == last }
    }
}
