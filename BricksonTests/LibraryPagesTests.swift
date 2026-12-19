import Foundation
import Testing
@testable import Brickson

/// A long list in Settings shown a page at a time (`LibraryPages`): a
/// category's phrase rows and the Move question's places, once a category
/// holds more than 64 (docs/DECISIONS.md, "Long lists show a page at a
/// time").
struct LibraryPagesTests {
    /// A list of 64 rows or fewer shows whole, with no line and no
    /// Previous or Next, as every list did before; one more row makes two
    /// pages. Fails if the pages start at another length, as when
    /// `isPaged` compared with `>=`, which would put a line and two rows
    /// above a list of exactly 64; or if an empty list had no page, which
    /// would leave the screen nothing to show.
    @Test func aListOf64OrFewerShowsWhole() {
        for rows in [0, 1, 3, 63, 64] {
            let pages = LibraryPages(rows: rows)
            #expect(!pages.isPaged)
            #expect(pages.count == 1)
            #expect(pages.rows(of: 0) == 0..<rows)
            #expect(!pages.hasPage(before: 0))
            #expect(!pages.hasPage(after: 0))
        }
        let pages = LibraryPages(rows: 65)
        #expect(pages.isPaged)
        #expect(pages.count == 2)
        #expect(pages.rows(of: 0) == 0..<64)
        #expect(pages.rows(of: 1) == 64..<65)
    }

    /// The longest category the app allows, as the line says it: eight
    /// pages, the second "65 through 128 of 500" and the last "449 through
    /// 500". Fails if the line counts from zero, if the last page runs
    /// past the list, or if the line's widest numbers are narrower than a
    /// page's.
    @Test func theLongestCategoryShowsEightPages() {
        let pages = LibraryPages(rows: LibraryRules.mostPhrasesInACategory)
        #expect(pages.rowsPerPage == 64)
        #expect(pages.count == 8)
        #expect(pages.position(of: 0) == .init(first: 1, last: 64, total: 500))
        #expect(pages.position(of: 1) == .init(first: 65, last: 128, total: 500))
        #expect(pages.position(of: 7) == .init(first: 449, last: 500, total: 500))
        #expect(pages.widest == .init(first: 500, last: 500, total: 500))
        #expect(!pages.position(of: 1).isOneRow)
        #expect(LibraryPages(rows: 65).position(of: 1) == .init(first: 65, last: 65, total: 65))
        #expect(LibraryPages(rows: 65).position(of: 1).isOneRow)
    }

    /// The line above Previous and Next names the page's rows, run from
    /// its first to its last, or alone when the page shows one row. Its
    /// widest form always runs from one number to another, so the line
    /// keeps room for every page's. Fails if the line names the wrong
    /// rows, says "65 through 65", or keeps room only for the shorter
    /// form of one row.
    @Test func theLineNamesThePagesRows() {
        let longest = LibraryPages(rows: 500)
        #expect(longest.line(of: 1, naming: .phrases) == "Phrases 65 through 128 of 500.")
        #expect(longest.line(of: 7, naming: .places) == "Places 449 through 500 of 500.")
        #expect(longest.widestLine(naming: .phrases) == "Phrases 500 through 500 of 500.")
        let oneMore = LibraryPages(rows: 65)
        #expect(oneMore.line(of: 1, naming: .phrases) == "Phrase 65 of 65.")
        #expect(oneMore.line(of: 1, naming: .places) == "Place 65 of 65.")
        #expect(oneMore.widestLine(naming: .places) == "Places 65 through 65 of 65.")
        for page in 0..<longest.count {
            #expect(longest.line(of: page, naming: .phrases).count <= longest.widestLine(naming: .phrases).count)
        }
    }

    /// Every row is on exactly one page, in the list's order, each page
    /// holds at most a page's rows, and every page but the last is full,
    /// so a row keeps its page while the list keeps its length. The page
    /// holding a row shows it. Fails if a row is shown twice or never, as
    /// when a page's end was its own size and not the next page's start;
    /// if `page(holding:)` rounds up; or if a page is empty.
    @Test func everyRowIsOnExactlyOnePage() {
        for rowsPerPage in 1...6 {
            for rows in 0...20 {
                let pages = LibraryPages(rows: rows, rowsPerPage: rowsPerPage)
                let shown = (0..<pages.count).flatMap { Array(pages.rows(of: $0)) }
                #expect(shown == Array(0..<rows), "\(rows) rows, \(rowsPerPage) a page")
                for page in 0..<pages.count {
                    let range = pages.rows(of: page)
                    #expect(range.count <= rowsPerPage)
                    #expect(rows == 0 || !range.isEmpty)
                    if page < pages.count - 1 { #expect(range.count == rowsPerPage) }
                    // The line's words: one more than the row numbers.
                    let position = pages.position(of: page)
                    #expect(position.first == range.lowerBound + 1 || rows == 0)
                    #expect(position.last == range.upperBound)
                    #expect(position.total == rows)
                    #expect(String(position.last).count <= String(pages.widest.last).count)
                }
                for row in 0..<rows {
                    #expect(pages.rows(of: pages.page(holding: row)).contains(row))
                }
            }
        }
    }

    /// Previous turns to the page before and Next to the page after, and
    /// each stops at an end: Previous on the first page and Next on the
    /// last show dimmed in their place. A page out of the list's range
    /// is brought within it, so a category that shrank while one of its
    /// later pages showed shows its last page. Fails if Previous or Next
    /// offers a page that does not exist, or one is missing between the
    /// ends; or if a page past the end shows no rows.
    @Test func previousAndNextStopAtTheEnds() {
        let pages = LibraryPages(rows: 10, rowsPerPage: 4)
        #expect(pages.count == 3)
        #expect((0..<3).map(pages.hasPage(before:)) == [false, true, true])
        #expect((0..<3).map(pages.hasPage(after:)) == [true, true, false])
        #expect(pages.clamped(-1) == 0)
        #expect(pages.clamped(3) == 2)
        #expect(pages.clamped(99) == 2)
        #expect(pages.rows(of: 99) == 8..<10)
        #expect(pages.page(holding: 99) == 2)
        #expect(pages.page(holding: -1) == 0)
        // A category that lost rows while its third page showed.
        let shrunk = LibraryPages(rows: 6, rowsPerPage: 4)
        #expect(shrunk.clamped(2) == 1)
        #expect(shrunk.rows(of: 2) == 4..<6)
        #expect(!shrunk.hasPage(after: 2))
    }

    /// A turn to a short last page keeps Previous and Next where they
    /// were, however far the list was scrolled while any of Next showed:
    /// the room under them lets the list's end stay below what shows. The
    /// list is the Settings screen's own: a gutter round its content, the
    /// rows' gap between Next and the page, and what shows of it from
    /// `SettingsScreenFrames`: here from 206 to 804.3 points, as the Mac
    /// measured an iPhone 17 simulator's Move question when a turn pulled
    /// its list down 312 points
    /// (docs/log/2026-12-09-backup-resource-budget.md). Fails if the room
    /// leaves out the gutter, which leaves a list scrolled to Next's foot a
    /// gutter past the new end, or keeps the gap as well, which is more
    /// room than any reachable place needs; and if a page with no room, as
    /// before, kept the list in place, since the check would then test
    /// nothing.
    @Test func aTurnToAShortPageKeepsTheListWhereItWas() {
        let gutter = SettingsMetrics.gutter
        let spacing = SettingsMetrics.rowSpacing
        let screen = SettingsScreenFrames(
            stack: CGRect(x: 0, y: 142, width: 402, height: 662.3),
            safeArea: HomeLayout.Insets(top: 64, leading: 0, bottom: 0, trailing: 0),
            gutter: gutter
        )
        let shown = screen.content.height
        let room = LibraryPages.roomUnderTheTurns(shown: shown, gutter: gutter, spacing: spacing)
        #expect(room == shown + gutter - spacing)

        // How far the list can scroll: its content, a gutter above and
        // below, less what shows with a gutter above and below.
        func furthest(nextFoot: CGFloat, page: CGFloat, room: CGFloat) -> CGFloat {
            max(0, gutter + nextFoot + spacing + max(page, room) + gutter - (shown + 2 * gutter))
        }
        for nextFoot: CGFloat in [94, 450, 2_000] {
            // Scrolled until only Next's last point shows under the bar:
            // the furthest a person can scroll and still choose it.
            let reached = gutter + nextFoot - 0.5
            for page: CGFloat in [0, 78, 78 * 5 + spacing * 4] {
                #expect(furthest(nextFoot: nextFoot, page: page, room: room) >= reached)
                #expect(furthest(nextFoot: nextFoot, page: page, room: 0) < reached)
            }
        }
        // Every full page is taller than the room on any screen Settings
        // can have, so only a short last page gains it.
        let leastFullPage = 64 * SettingsMetrics.rowHeight + 63 * spacing
        #expect(LibraryPages.roomUnderTheTurns(shown: 2_000, gutter: gutter, spacing: spacing) < leastFullPage)
        #expect(LibraryPages.roomUnderTheTurns(shown: 0, gutter: gutter, spacing: gutter + 1) == 0)
    }
}
