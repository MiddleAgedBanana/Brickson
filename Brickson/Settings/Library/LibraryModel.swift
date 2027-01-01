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

    /// What happened to a change, and its turn: when it was asked for,
    /// which is how new its line is (`say`).
    nonisolated struct Answered: Sendable {
        let outcome: Outcome
        let turn: Turn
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
    /// did. Each time it is set or cleared it takes a turn, even in the
    /// words it had (`stamp`).
    var libraryResult: String? {
        didSet { stamp(.library) }
    }
    /// The line just above Restore from a Backup: what a restore did, or
    /// why a chosen file could not be restored (`LibraryBackupLines`).
    /// Each time it is set or cleared it takes a turn, even in the words
    /// it had, so the same file failing again while a change waits says
    /// so after the change saves.
    var backupResult: String? {
        didSet { stamp(.backup) }
    }
    /// Each category screen's line at its top: what the last delete of a
    /// phrase did. Only a screen whose line a write changes takes a turn,
    /// so a line a change keeps as it clears the others keeps its own;
    /// `say` gives its place a turn even in the words it had.
    var categoryResults: [UUID: String] = [:] {
        didSet {
            for id in Set(oldValue.keys).union(categoryResults.keys) where categoryResults[id] != oldValue[id] {
                stamp(.category(id))
            }
        }
    }
    /// How many times a line has been said at each place (`say`), so one
    /// said again in the words it had is a new answer (`answer(at:)`).
    private var timesSaid: [LinePlace: Int] = [:]
    /// Each place's line as it was last handed to VoiceOver, by its own
    /// screen or by the question that left it there (`lineToSay`). Whether
    /// VoiceOver then spoke it to the end is not known here.
    @ObservationIgnored private var handedOver: [LinePlace: LibraryAnswer] = [:]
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
    /// The turns taken so far (`nextTurn`).
    @ObservationIgnored private var turnsTaken = 0
    /// The turn of each place's line, where one was said or cleared
    /// there since `cleared`.
    @ObservationIgnored private var lineTurns: [LinePlace: Turn] = [:]
    /// Every line older than this is gone: the turn of the latest change
    /// kept, or of Settings' reset.
    @ObservationIgnored private var cleared = Turn(number: 0, lateRefusals: 0)
    /// The turn of the change whose lines the model is setting or
    /// clearing, so they are as new as that change and no newer.
    @ObservationIgnored private var speakingFor: Turn?
    /// The library as last read or written, which every visit to Settings
    /// shares in the app.
    private let kept: Kept
    /// This visit to Settings has read the library.
    @ObservationIgnored private var hasRead = false
    /// The read `load` started and has not finished, so a screen that needs
    /// the library waits for it rather than asking the store again.
    @ObservationIgnored private var reading: Task<Void, Never>?
    /// The editors and questions showing now, each by the name it gave
    /// itself, so a save that answers after the family left the one that
    /// asked knows it has gone (`isShowing`).
    @ObservationIgnored private var screensShowing: Set<UUID> = []
    /// Back to Talking has closed this visit to Settings (`settingsClosed`).
    @ObservationIgnored private var hasClosed = false
    /// The lines whose screens have opened since Settings did, or since it
    /// last reset to its first screen (`lineToSayAsItOpens`).
    @ObservationIgnored private var placesOpened: Set<LinePlace> = []
    /// The Move question's places last built, with the item they are for
    /// and the step of the library kept they were built from
    /// (`movePlaces`).
    @ObservationIgnored private var builtPlaces: (step: Int, item: LibraryItem, places: [LibraryMovePlace])?

    /// A model for one visit to Settings. The app passes `Kept.app`; a
    /// model made without one keeps its own, as each test's does.
    init(kept: Kept = Kept()) {
        self.kept = kept
    }

    /// A change asked for in this visit to Settings, or in one that closed,
    /// has not answered yet. The rows that open a question about a phrase
    /// or a category are dimmed until every change has, so no such question
    /// opens on a library a save is about to replace (`LibraryAskingRow`;
    /// docs/DECISIONS.md, "The Library's question screens").
    var isSaving: Bool { kept.changesWaiting > 0 }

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
    ///
    /// The change takes its turn as it joins the queue, so changes' turns
    /// follow the order they are stored in, and its line is said in that
    /// turn (`say`). It counts as waiting (`isSaving`) from then until it
    /// answers.
    @discardableResult
    func perform(
        _ edit: LibraryEdit,
        in container: ModelContainer,
        restBoard: UUID?,
        read: @escaping LibraryStoreQueue.Read = LibraryEditor.read
    ) async -> Answered {
        let turn = nextTurn()
        kept.changesWaiting += 1
        defer { kept.changesWaiting -= 1 }
        let outcome = finish(await store.perform(edit, in: container, starter: starter, restBoard: restBoard, using: read), turn: turn)
        return Answered(outcome: outcome, turn: turn)
    }

    /// Writes a plan made earlier, such as a restore's, or nothing at all,
    /// taking its turn, and counting as waiting, as `perform` does.
    @discardableResult
    func apply(_ plan: LibraryPlan, in container: ModelContainer) async -> Answered {
        let turn = nextTurn()
        kept.changesWaiting += 1
        defer { kept.changesWaiting -= 1 }
        let outcome = finish(await store.apply(plan, to: container), turn: turn)
        return Answered(outcome: outcome, turn: turn)
    }

    /// Keeps what a change asked for in `turn` did. Internal so tests can
    /// hand it answers in any order; the app's answers come only from the
    /// queue.
    func finish(_ answer: LibraryStoreQueue.Answer, turn: Turn) -> Outcome {
        keep(answer.stored)
        // A line says what the last change did, so a change that saved
        // must not leave an older line saying something no longer true,
        // even where a later step's answer, such as a read asked after
        // it, was kept first. A line said since the change was asked, such
        // as why a backup chosen while it saved cannot be opened, or a
        // later change's, is newer and stays, whichever answered first:
        // changes take their turns in the order they join the queue. A
        // change that changed nothing, such as an item left where it is,
        // made no line untrue, so every line stays, and one still waiting
        // for its words is said after it.
        if case .saved(let plan) = answer.outcome, !plan.changes.isEmpty {
            speaking(for: turn) {
                if lineTurn(at: .backup) < turn {
                    backupResult = nil
                }
                // What a delete did stays true. That a change could not be
                // saved does not once the next one is.
                if let line = libraryResult, LibraryMessages.anyChange.contains(line), lineTurn(at: .library) < turn {
                    libraryResult = nil
                }
                categoryResults = categoryResults.filter { turn < lineTurn(at: .category($0.key)) }
            }
            cleared = max(cleared, turn)
            // "Change not saved" beside this change's "Saved." would read
            // as being about it. A change refused since this one was asked
            // still stands.
            kept.lateRefusals.settled = max(kept.lateRefusals.settled, turn.lateRefusals)
        }
        return answer.outcome
    }

    /// Keeps `stored` unless a later step's library is kept already, and
    /// says whether it did.
    @discardableResult
    private func keep(_ stored: LibraryStoreQueue.Stored) -> Bool {
        kept.keep(stored)
    }

    // MARK: Lines and their turns

    /// When something was asked for or said, in the order of everything
    /// asked for and said in this visit to Settings. A change takes its
    /// turn as it joins the store's queue (`perform`, `apply`); a line a
    /// screen sets itself, such as why a chosen backup cannot be opened,
    /// takes the next turn as it is said.
    nonisolated struct Turn: Comparable, Sendable {
        fileprivate let number: Int
        /// How many late refusals there had been as the turn was taken
        /// (`LateRefusals.count`), so a change that saves ends only those.
        fileprivate let lateRefusals: Int

        static func < (lhs: Turn, rhs: Turn) -> Bool {
            lhs.number < rhs.number
        }
    }

    /// Where a line is said.
    nonisolated enum LinePlace: Hashable, Sendable {
        /// At the top of the Library.
        case library
        /// Just above Restore from a Backup.
        case backup
        /// At the top of a category's screen.
        case category(UUID)
    }

    /// The next turn. A change takes one as it joins the queue; tests take
    /// them to hand `finish` answers in the order they were asked.
    func nextTurn() -> Turn {
        turnsTaken += 1
        return Turn(number: turnsTaken, lateRefusals: kept.lateRefusals.count)
    }

    /// Says `line` at `place` for the change asked for in `turn`, unless a
    /// newer line stands there, and says whether it did. A change's line
    /// is as new as the change: it says what the library was as the change
    /// was stored. Whether a save's words share a name is worked out after
    /// it answers, away from the main thread (`OffTheMainThread`), and its
    /// line waits for that; a restore's save can take a while. Meanwhile a
    /// later change clears the older lines as it answers (`finish`), a
    /// backup chosen since says why it cannot be opened, or Settings
    /// resets. The change's line then stays unsaid, as it would have been
    /// had it been ready as its save answered, so it never replaces a
    /// newer line or brings back one a later change cleared
    /// (docs/DECISIONS.md, "Large libraries stay responsive").
    ///
    /// `question` names a screen that says what the change did itself, in
    /// full, and leaves `line` on the screen underneath: while it shows,
    /// VoiceOver is given the answer from it. Once it has gone nothing gives
    /// it, and the line is there to be said (`lineToSay`).
    @discardableResult
    func say(_ line: String, at place: LinePlace, in turn: Turn, saidOn question: UUID? = nil) -> Bool {
        guard lineTurn(at: place) <= turn else { return false }
        speaking(for: turn) {
            switch place {
            case .library: libraryResult = line
            case .backup: backupResult = line
            case .category(let id): categoryResults[id] = line
            }
            // Said again in the words it had, the line is still as new as
            // this change.
            stamp(place)
        }
        timesSaid[place, default: 0] += 1
        if let question, isShowing(question) {
            handedOver[place] = answer(at: place)
        }
        return true
    }

    /// Says a line no change made, such as why a chosen backup cannot be
    /// opened or used: the newest line at `place`, in a turn of its own.
    /// Words shown while something is under way, such as "Checking the
    /// backup…", are set instead (`backupResult`): they answer nothing, and
    /// VoiceOver hears them only as the words change.
    func say(_ line: String, at place: LinePlace, saidOn question: UUID? = nil) {
        say(line, at: place, in: nextTurn(), saidOn: question)
    }

    /// The words VoiceOver has yet to be given of the line at `place`, or
    /// nil where there are none. The line's screen asks as the line changes
    /// and as the screen opens, since a screen that first shows with its
    /// line in place shows SwiftUI no change: a category just added, or a
    /// restore that finished after the family left the Library. Each answer
    /// is handed out once, whichever comes first, so a later visit never
    /// repeats it, and one cleared before it was handed out is never said.
    func lineToSay(at place: LinePlace) -> String? {
        let line = answer(at: place)
        guard handedOver[place] != line else { return nil }
        handedOver[place] = line
        return line.words
    }

    /// The line at `place` as its screen shows it (`LibraryResultLine`):
    /// its words, and how many were said there, so VoiceOver hears a line
    /// said again in the words it had, even one a change cleared and said
    /// anew before the screen drew it empty.
    func answer(at place: LinePlace) -> LibraryAnswer {
        let words = switch place {
        case .library: libraryResult
        case .backup: backupResult
        case .category(let id): categoryResults[id]
        }
        return LibraryAnswer(words: words, count: timesSaid[place] ?? 0)
    }

    /// How new the line at `place` is: the turn it was said or cleared in,
    /// or the latest clearing of every line, whichever is newer.
    private func lineTurn(at place: LinePlace) -> Turn {
        max(cleared, lineTurns[place] ?? cleared)
    }

    /// The line at `place` was set or cleared: in the turn of the change
    /// the model speaks for, or in a turn of its own.
    private func stamp(_ place: LinePlace) {
        lineTurns[place] = speakingFor ?? nextTurn()
    }

    /// Sets or clears lines for the change asked for in `turn`.
    private func speaking(for turn: Turn, _ body: () -> Void) {
        speakingFor = turn
        body()
        speakingFor = nil
    }

    // MARK: Refusals

    /// Tells the family that a change was refused, for `reason`, wherever
    /// they are as its answer comes, so no failed save is silent (invariant
    /// 5). A save is usually too quick for anyone to have left the screen
    /// that asked; a very large library or a busy device makes room for it.
    ///
    /// While the screen that asked is the one in front, it says `reason`
    /// itself (`onScreen`), and nothing else does. Once it is not:
    ///
    /// - The line at the foot of Settings and Home's status line say
    ///   "Change not saved" (`Kept.lateRefusals`), so it is in sight on
    ///   every screen, wherever that screen is scrolled to.
    /// - The Library or a category's screen, where one of those is in
    ///   front, says it on its own line too, in words that line keeps room
    ///   for (`LibraryMessages.onALine`), so nothing moves, and VoiceOver
    ///   hears it from there. Anywhere else Home gives VoiceOver the words.
    ///
    /// That line is the newest at its place whatever has been said or has
    /// saved since the change was asked, because nobody has been told of it
    /// yet. A change that saved needs none of this: the screen in front
    /// shows the library as it now is.
    ///
    /// - Parameters:
    ///   - screen: the name the screen that asked gave itself.
    ///   - route: the route in front as it asked, which is its own.
    ///   - front: the route in front now. Going Back changes it at once,
    ///     while the screen left behind shows until it has slid away.
    ///   - backupLine: what the line above Restore says instead, where the
    ///     change was a restore's and the Library is in front.
    func tellRefusal(
        _ reason: String,
        askedOn screen: UUID,
        at route: SettingsRoute?,
        front: SettingsRoute?,
        backupLine: String? = nil,
        onScreen: (String) -> Void
    ) {
        if !hasClosed, front == route, isShowing(screen) {
            onScreen(reason)
            return
        }
        kept.lateRefusals.count += 1
        switch hasClosed ? nil : front {
        case .library?:
            say(backupLine ?? LibraryMessages.onALine(reason), at: backupLine == nil ? .library : .backup)
        case .libraryCategory(let id)?:
            say(LibraryMessages.onALine(reason), at: .category(id))
        default:
            kept.lateRefusals.forHomeToSay += 1
        }
    }

    /// Back to Talking was chosen: from now on no screen of this visit
    /// tells the family anything, even while Settings slides away.
    func settingsClosed() {
        hasClosed = true
    }

    /// The words VoiceOver has yet to be given of the line at `place` as its
    /// screen opens (`lineToSay`). The Library and a category's screen
    /// first take a late refusal onto their line, unless it is there
    /// already: they are where the family can try again. Settings' foot and
    /// Home then stop saying it, but only as a screen opens for the first
    /// time, at its top, where its line is: one the family comes back to
    /// can still be scrolled past it.
    func lineToSayAsItOpens(at place: LinePlace) -> String? {
        let opensAtItsTop = placesOpened.insert(place).inserted
        if !hasClosed, place != .backup, kept.lateRefusals.stand {
            if opensAtItsTop {
                kept.lateRefusals.settled = kept.lateRefusals.count
            }
            if !LibraryMessages.anyChange.contains(answer(at: place).words ?? "") {
                say(LibraryEditError.saveFailed.message, at: place)
            }
        }
        return lineToSay(at: place)
    }

    // MARK: Screens a save may outlast

    /// An editor or a question, named by `screen`, is showing.
    func screenAppeared(_ screen: UUID) {
        screensShowing.insert(screen)
    }

    /// That screen has gone; a later one that showed first stays.
    func screenDisappeared(_ screen: UUID) {
        screensShowing.remove(screen)
    }

    /// Whether the screen that asked for a change still shows as its save
    /// answers: only then does New Category open the category it added in
    /// its place, and only then has a question said its answer itself.
    func isShowing(_ screen: UUID) -> Bool {
        screensShowing.contains(screen)
    }

    /// Settings went back to its first screen: nothing a Library screen
    /// said or was asked is kept.
    func reset() {
        libraryResult = nil
        backupResult = nil
        categoryResults = [:]
        // Newer than every change asked for before it, so none of their
        // lines is said after it.
        cleared = nextTurn()
        placesOpened = []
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

    /// Where `item` can go, in Home's order (`LibraryMovePlace`), in the
    /// library as last read. Built once for each library kept and each
    /// item, and handed out as the same array after that, so a Move
    /// question that draws again neither builds a full category's places
    /// again nor has SwiftUI compare a new array with the last one place by
    /// place: two arrays that share their storage are equal at once
    /// (docs/DECISIONS.md, "Large libraries stay responsive"). It reads
    /// the library kept each time, so a screen that asks is told when a
    /// save replaces it, as one that reads the library is.
    func movePlaces(for item: LibraryItem) -> [LibraryMovePlace] {
        guard let snapshot else { return [] }
        if let built = builtPlaces, built.step == kept.step, built.item == item {
            return built.places
        }
        let places = switch item {
        case .phrase(let id): LibraryMovePlace.places(movingPhrase: id, in: snapshot)
        case .category(let id): LibraryMovePlace.places(movingCategory: id, in: snapshot)
        }
        builtPlaces = (step: kept.step, item: item, places: places)
        return places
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
    /// The changes refused after the family had left the screen that asked
    /// (`tellRefusal`), from any visit to Settings. The line at the foot of
    /// Settings and Home's status line say "Change not saved" while any
    /// `stand`: until the Library or a category opens at its top with the
    /// words on its line (`lineToSayAsItOpens`), or a change asked for since
    /// saves (`finish`).
    nonisolated struct LateRefusals: Equatable {
        /// How many there have been.
        fileprivate(set) var count = 0
        /// How many of them came with no Library line in front to say so.
        /// Home gives VoiceOver the words as each of these is added.
        fileprivate(set) var forHomeToSay = 0
        /// How many of them, the first ones, no longer need telling.
        fileprivate(set) var settled = 0

        var stand: Bool { settled < count }
    }

    /// The library as last read or written, with the queue's step that
    /// found it and how many changes have yet to answer. The app keeps one
    /// (`app`) for every visit to Settings, since it has one store and one
    /// queue (`LibraryStoreQueue.shared`): a visit that closed may still be
    /// saving (a restore saves after the family leaves), and its answer
    /// then reaches the visit open now, so no screen shows, and Export
    /// never shares, a library older than a save the app made, and no
    /// question opens while it waits. An answer from an earlier step
    /// changes nothing, so a read that answers late never brings back a
    /// library a later read or change replaced.
    @Observable
    final class Kept {
        /// The app's one record, for every visit to Settings.
        static let app = Kept()

        fileprivate(set) var snapshot: LibrarySnapshot?
        fileprivate(set) var readFailure: String?
        fileprivate(set) var exportRefusal: String?
        /// Changes asked for, from any visit to Settings, that have not
        /// answered yet (`isSaving`).
        fileprivate(set) var changesWaiting = 0
        /// Changes refused after the family left the screen that asked.
        fileprivate(set) var lateRefusals = LateRefusals()
        /// The queue's step whose library is kept, which also names that
        /// library for what is built from it (`movePlaces`): each library
        /// kept has a later step than the one before.
        @ObservationIgnored fileprivate private(set) var step = 0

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
