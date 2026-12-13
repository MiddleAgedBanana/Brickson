import Foundation
import Observation
import SwiftData

/// What the Library's screens share while Settings is open: the library as
/// last read or written (`Kept`, one for the app), the words each screen
/// keeps a line for, a backup waiting for its answer, and where the row
/// that opened a question was.
///
/// The screens hold identities and this snapshot, never stored objects:
/// every change is planned (`LibraryEdit.plan`) and written in one save of
/// its own (`LibraryEditor.apply`), or not at all, and Home's own query
/// sees it (docs/DECISIONS.md, "Editing the library"). Reads and saves run
/// on `LibraryStoreQueue`, away from the main thread, so a large library
/// never holds up a screen while it is read or saved (docs/DECISIONS.md,
/// "Large libraries stay responsive").
@Observable
final class LibraryModel {
    /// What happened to a change.
    nonisolated enum Outcome: Equatable, Sendable {
        case saved(LibraryPlan)
        /// Nothing was changed, for this reason.
        case refused(String)
    }

    /// The library as last read or written; nil until it is first read,
    /// and nil again when a read finds the store cannot be read, so Export
    /// cannot share, and Restore cannot plan against, a library read
    /// before it failed (docs/DECISIONS.md, "Exporting and restoring a
    /// backup").
    var snapshot: LibrarySnapshot? { kept.snapshot }
    /// Why the library could not be read, where it could not.
    var readFailure: String? { kept.readFailure }
    /// Why Export cannot share `snapshot`, or nil where it can: checked
    /// with each read and save, never while a screen draws.
    var exportRefusal: String? { kept.exportRefusal }
    /// The Library's line at its top: what the last delete of a category
    /// did.
    var libraryResult: String? {
        didSet { linesSaid += 1 }
    }
    /// The line under Restore from a Backup: why a chosen file could not
    /// be restored.
    var backupResult: String? {
        didSet { linesSaid += 1 }
    }
    /// Each category screen's line at its top: what the last delete of a
    /// phrase did.
    var categoryResults: [UUID: String] = [:] {
        didSet { linesSaid += 1 }
    }
    /// Counts each time one of the lines above is set or cleared, so a
    /// line worked out after its save answered is said only where nothing
    /// has been said since (`sayLate`).
    @ObservationIgnored private(set) var linesSaid = 0
    /// The backup chosen for the Restore question, with what each choice
    /// would do.
    var restore: RestoreChoices?
    /// A valid v1 backup outside the one-step budget, kept as source bytes and
    /// a bounded index so the family can add one part at a time.
    var recovery: RecoveryRestore?
    /// Where the row that opened the question on screen now was as it was
    /// chosen: in its screen's content (`SettingsMetrics.contentSpace`),
    /// less what that screen had scrolled. Every Settings screen's content
    /// starts at the same place in the window, so this is where the row
    /// was in the question's content as it first shows, and the way back
    /// takes its place (`LibraryQuestionPlace`).
    var askedFrom: CGRect?
    /// That row was the last control of its screen, so a look anywhere
    /// under it met it too.
    var askedFromLast = false

    /// The bundled starter library, so a replace can tell untouched starter
    /// phrases from the person's own words. Without it every word counts as
    /// theirs, which only makes Replace more careful.
    let starter: LibrarySnapshot? = try? StarterLibrary.bundled()

    /// Every read and save, one at a time, in the order asked.
    private let store = LibraryStoreQueue.shared
    /// The library as last read or written, which every visit to Settings
    /// shares in the app.
    private let kept: Kept
    /// This visit to Settings has read the library.
    @ObservationIgnored private var hasRead = false
    /// The read `load` started and has not finished, so a screen that needs
    /// the library waits for it rather than asking the store again.
    @ObservationIgnored private var reading: Task<Void, Never>?
    /// The New Category screen showing now, so a save that answers after
    /// the family left that screen opens the category it added only from
    /// the screen that asked for it.
    @ObservationIgnored private var newCategoryScreen: UUID?

    /// A model for one visit to Settings. The app passes `Kept.app`; a
    /// model made without one keeps its own, as each test's does.
    init(kept: Kept = Kept()) {
        self.kept = kept
    }

    /// This visit has read the library and no read is under way, so a
    /// screen that needs it can open now.
    var isRead: Bool {
        reading == nil && hasRead && snapshot != nil
    }

    /// Makes sure this visit has read the library, away from the main
    /// thread: waits for the read already under way, or reads it where
    /// this visit has not yet, or where nothing is kept (the last read
    /// failed). A library kept is current after that, because every change
    /// in the app answers with the library as stored after it, and the
    /// answer reaches every visit (`Kept`). `read` exists so tests can make
    /// the read fail; the app never passes it.
    func load(_ container: ModelContainer, read: @escaping LibraryStoreQueue.Read = LibraryEditor.read) async {
        if reading == nil, !hasRead || snapshot == nil {
            reading = Task {
                await refresh(container, read: read)
                reading = nil
            }
        }
        await reading?.value
    }

    /// Reads the library afresh, or keeps no library and says why it could
    /// not be read. `read` is as for `load`.
    func refresh(_ container: ModelContainer, read: @escaping LibraryStoreQueue.Read = LibraryEditor.read) async {
        keep(await store.read(container, using: read))
        hasRead = true
    }

    /// Plans `edit` against the library as stored now and writes it in one
    /// save, or changes nothing and says why. It reads the store as
    /// `refresh` does, so a read that fails here keeps no library either.
    ///
    /// - Parameter restBoard: the category Home's rest board shows
    ///   (`SetupRecord.restBoardCategory`), read as the change is made,
    ///   because Home shows it whatever it holds (`LibraryEdit.plan`).
    @discardableResult
    func perform(
        _ edit: LibraryEdit,
        in container: ModelContainer,
        restBoard: UUID?,
        read: @escaping LibraryStoreQueue.Read = LibraryEditor.read
    ) async -> Outcome {
        finish(await store.perform(edit, in: container, starter: starter, restBoard: restBoard, using: read))
    }

    /// Writes a plan made earlier, such as a restore's, or nothing at all.
    @discardableResult
    func apply(_ plan: LibraryPlan, in container: ModelContainer) async -> Outcome {
        finish(await store.apply(plan, to: container))
    }

    /// Keeps what a change did. Internal so tests can hand it answers in
    /// any order; the app's answers come only from the queue.
    func finish(_ answer: LibraryStoreQueue.Answer) -> Outcome {
        if keep(answer.stored), case .saved = answer.outcome {
            // A line says what the last change did, so a later one must
            // not leave it saying something no longer true. An answer from
            // an earlier step than the library kept leaves the lines too:
            // they may already speak of a later change.
            categoryResults = [:]
            backupResult = nil
        }
        return answer.outcome
    }

    /// Keeps `stored` unless a later step's library is kept already, and
    /// says whether it did.
    @discardableResult
    private func keep(_ stored: LibraryStoreQueue.Stored) -> Bool {
        kept.keep(stored)
    }

    // MARK: Lines said late

    /// Where a line worked out after its save answered goes.
    enum LateLine {
        /// Under Restore from a Backup.
        case backup
        /// At the top of a category's screen.
        case category(UUID)
    }

    /// Says `line` at `place`, unless a line was set or cleared since
    /// `mark` (`linesSaid` as its save answered), and says whether it did.
    /// Whether a save's words share a name is worked out after the save,
    /// away from the main thread (`OffTheMainThread`), and the line waits
    /// for it; meanwhile a later change can clear the lines (`finish`), or
    /// a backup chosen since can say why it cannot be opened. The late
    /// line then stays unsaid, as it would have been had it been ready as
    /// its save answered, so it never replaces a later line or brings
    /// back one a later change cleared (docs/DECISIONS.md, "Large
    /// libraries stay responsive").
    @discardableResult
    func sayLate(_ line: String, at place: LateLine, since mark: Int) -> Bool {
        guard linesSaid == mark else { return false }
        switch place {
        case .backup: backupResult = line
        case .category(let id): categoryResults[id] = line
        }
        return true
    }

    // MARK: The New Category screen

    /// A New Category screen, named by `screen`, is showing.
    func newCategoryScreenAppeared(_ screen: UUID) {
        newCategoryScreen = screen
    }

    /// That screen has gone; a later one that showed first stays.
    func newCategoryScreenDisappeared(_ screen: UUID) {
        if newCategoryScreen == screen {
            newCategoryScreen = nil
        }
    }

    /// The category a New Category screen added may open in its place:
    /// only while that same screen is showing.
    func opensAddedCategory(from screen: UUID) -> Bool {
        newCategoryScreen == screen
    }

    /// Settings went back to its first screen: nothing a Library screen
    /// said or was asked is kept.
    func reset() {
        libraryResult = nil
        backupResult = nil
        categoryResults = [:]
        restore = nil
        recovery = nil
        askedFrom = nil
        askedFromLast = false
    }

    // MARK: Reading the snapshot

    func category(_ id: UUID) -> LibrarySnapshot.Category? {
        snapshot?.categories.first { $0.id == id }
    }

    /// The phrase and the category that holds it.
    func phrase(_ id: UUID) -> (phrase: LibrarySnapshot.Phrase, category: LibrarySnapshot.Category)? {
        guard let snapshot, let location = snapshot.location(ofPhrase: id) else { return nil }
        let category = snapshot.categories[location.category]
        return (category.phrases[location.phrase], category)
    }

    /// Why `edit` would be refused on the library as last read, or nil
    /// where it would not: a control that would only be refused is dimmed
    /// in place, with this reason beside it. Screens ask as they draw, so
    /// this applies the plan's rules without counting what the edit changes
    /// (`LibraryEdit.rejection`). `restBoard` is as for `perform`.
    func refusal(of edit: LibraryEdit, restBoard: UUID?) -> String? {
        guard let snapshot else { return readFailure }
        return edit.rejection(in: snapshot, starter: starter, restBoard: restBoard)?.message
    }
}

extension LibraryModel {
    /// The library as last read or written, with the queue's step that
    /// found it. The app keeps one (`app`) for every visit to Settings,
    /// since it has one store and one queue (`LibraryStoreQueue.shared`):
    /// a visit that closed may still be saving (a restore saves after the
    /// family leaves), and its answer then reaches the visit open now, so
    /// no screen shows, and Export never shares, a library older than a
    /// save the app made. An answer from an earlier step changes nothing,
    /// so a read that answers late never brings back a library a later
    /// read or change replaced.
    @Observable
    final class Kept {
        /// The app's one record, for every visit to Settings.
        static let app = Kept()

        fileprivate(set) var snapshot: LibrarySnapshot?
        fileprivate(set) var readFailure: String?
        fileprivate(set) var exportRefusal: String?
        /// The queue's step whose library is kept.
        @ObservationIgnored private var step = 0

        /// Keeps `stored` unless a later step's library is kept already,
        /// and says whether it did.
        fileprivate func keep(_ stored: LibraryStoreQueue.Stored) -> Bool {
            guard stored.step > step else { return false }
            step = stored.step
            switch stored.library {
            case .success(let library):
                snapshot = library
                readFailure = nil
            case .failure(let error):
                snapshot = nil
                readFailure = error.message
            }
            exportRefusal = stored.exportRefusal
            return true
        }
    }
}
