import Foundation
import Observation
import SwiftData

/// What the Library's screens share while Settings is open: the library as
/// last read or written, the words each screen keeps a line for, a backup
/// waiting for its answer, and where the row that opened a question was.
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

    /// The library as last read or written; nil until the Library opens,
    /// and nil again when `refresh` finds the store cannot be read, so
    /// Export cannot share, and Restore cannot plan against, a library
    /// read before it failed (docs/DECISIONS.md, "Exporting and restoring
    /// a backup").
    private(set) var snapshot: LibrarySnapshot?
    /// Why the library could not be read, where it could not.
    private(set) var readFailure: String?
    /// Why Export cannot share `snapshot`, or nil where it can: checked
    /// with each read and save, never while a screen draws.
    private(set) var exportRefusal: String?
    /// The Library's line at its top: what the last delete of a category
    /// did.
    var libraryResult: String?
    /// The line under Restore from a Backup: why a chosen file could not
    /// be restored.
    var backupResult: String?
    /// Each category screen's line at its top: what the last delete of a
    /// phrase did.
    var categoryResults: [UUID: String] = [:]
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
    /// The queue's step whose library is kept. An answer from an earlier
    /// step changes nothing, so a read that answers late never brings back
    /// a library a later read or change replaced.
    @ObservationIgnored private var keptStep = 0
    /// The read `load` started and has not finished, so a screen that needs
    /// the library waits for it rather than asking the store again.
    @ObservationIgnored private var reading: Task<Void, Never>?

    /// The library has been read and no read is under way, so a screen
    /// that needs it can open now.
    var isRead: Bool {
        reading == nil && snapshot != nil
    }

    /// Makes sure the library has been read, away from the main thread:
    /// waits for the read already under way, or reads it where nothing is
    /// kept (none was read yet, or the last read failed). A library kept
    /// is current, because every change made here answers with the library
    /// as stored after it. `read` exists so tests can make the read fail;
    /// the app never passes it.
    func load(_ container: ModelContainer, read: @escaping LibraryStoreQueue.Read = LibraryEditor.read) async {
        if reading == nil, snapshot == nil {
            reading = Task {
                await refresh(container, read: read)
                reading = nil
            }
        }
        await reading?.value
    }

    /// Reads the library afresh, or keeps no library and says why it could
    /// not be read. `read` is as for `load`.
    func refresh(_ container: ModelContainer, read: LibraryStoreQueue.Read = LibraryEditor.read) async {
        keep(await store.read(container, using: read))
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
        read: LibraryStoreQueue.Read = LibraryEditor.read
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
        guard stored.step > keptStep else { return false }
        keptStep = stored.step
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
    /// in place, with this reason beside it. `restBoard` is as for
    /// `perform`.
    func refusal(of edit: LibraryEdit, restBoard: UUID?) -> String? {
        guard let snapshot else { return readFailure }
        do {
            _ = try edit.plan(in: snapshot, starter: starter, restBoard: restBoard)
            return nil
        } catch {
            return error.message
        }
    }
}
