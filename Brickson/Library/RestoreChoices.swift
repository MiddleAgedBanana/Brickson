import Foundation

/// What a backup the family chose would do to the library, for the Restore
/// question: Add (`LibraryImport.merge`) and Replace
/// (`LibraryImport.replace`), each checked for availability without retaining
/// both full plans. Only the choice the family activates is planned again and
/// returned. Nothing is written here (docs/DECISIONS.md, "Exporting and
/// restoring a backup").
struct RestoreChoices {
    nonisolated enum Choice: Sendable {
        case add, replace
    }

    /// Why a choice cannot run. Each has a sentence the family can read
    /// beside the dimmed choice.
    nonisolated enum Refusal: Error, Equatable, Sendable {
        /// The library's rules refuse it (`LibraryEditRejection`).
        case rejected(LibraryEditRejection)
        /// Replacing would remove words the person wrote that the backup
        /// does not have (docs/DECISIONS.md, "Replacing the library").
        case wouldRemoveOwnWords
        /// The backup would bring an everyday category whose name has a
        /// word too wide for Home's narrowest category button
        /// (`HomeWordRoom`). A backup's words are never changed on the way
        /// in, so it is refused whole.
        case nameTooWide(String)
        /// The category name is too long to measure or draw safely on Home.
        /// The backup remains unchanged for recovery elsewhere.
        case categoryNameTooLong
        /// A newly introduced SF Symbol name is too long for bounded lookup.
        case symbolNameTooLong
        /// Everything in the backup is already in the library.
        case nothingToAdd
        /// The library already matches the backup.
        case alreadyTheSame
        /// The retained recovery index no longer agrees with its source
        /// bytes. No partial or guessed import is offered.
        case damagedBackup
        case phraseTooLong

        var message: String {
            switch self {
            case .rejected(let rejection):
                rejection.message
            case .wouldRemoveOwnWords:
                String(localized: "Replacing would remove phrases or categories you wrote that aren't in this backup. Add it instead, then delete what you don't need.")
            case .nameTooWide(let word):
                String(localized: "A category in this backup has “\(word)” in its name, which is too wide for Home's category buttons.")
            case .categoryNameTooLong:
                BackupDecodeError.categoryNameTooLong.message
            case .symbolNameTooLong:
                String(localized: "A category in this backup has a picture name too long to use safely. The backup file was not changed.")
            case .nothingToAdd:
                String(localized: "Everything in this backup is already in your phrases.")
            case .alreadyTheSame:
                String(localized: "Your phrases already match this backup.")
            case .phraseTooLong:
                BackupDecodeError.phraseTooLong.message
            case .damagedBackup:
                BackupDecodeError.damaged.message
            }
        }

        /// What a restore's result line says: `message`, except that a
        /// sentence naming a word from the backup says it without the word.
        /// Every sentence the line can show is then in `everyResultLine`,
        /// laid out hidden before any shows, so a refusal never makes the
        /// line taller and moves the controls under it (AGENTS.md,
        /// "Controls keep their frames across every state of a screen").
        /// The reason beside a dimmed choice keeps the named `message`.
        var resultLine: String {
            switch self {
            case .nameTooWide:
                String(localized: "A category in this backup has a word in its name that is too wide for Home's category buttons.")
            case .rejected(.restBoardComesBackShort):
                String(localized: "This would bring back the category Home's rest board is set to show with fewer than four phrases, so Home would show it with empty spaces. First, in Set Up Step by Step, answer “Which phrases does Home show?” with Every Category or another category.")
            case .rejected, .wouldRemoveOwnWords, .categoryNameTooLong, .symbolNameTooLong,
                 .nothingToAdd, .alreadyTheSame, .damagedBackup, .phraseTooLong:
                message
            }
        }

        /// One of every refusal, naming `word` where one names a word, as
        /// `LibraryEditRejection.examples` does.
        static func examples(naming word: String = "") -> [Refusal] {
            LibraryEditRejection.examples(naming: word).map(Refusal.rejected) + [
                .wouldRemoveOwnWords, .nameTooWide(word), .categoryNameTooLong, .symbolNameTooLong,
                .nothingToAdd, .alreadyTheSame, .damagedBackup, .phraseTooLong,
            ]
        }

        /// What the recovery question's result line says when the part
        /// shown is refused: `resultLine`, except that a part whose words
        /// are all in the library already says so of the part, because the
        /// backup's other parts may still have words to add.
        var partResultLine: String {
            self == .nothingToAdd
                ? String(localized: "Everything in this part is already in your phrases.")
                : resultLine
        }

        /// Every sentence `resultLine` and `partResultLine` can say.
        static var everyResultLine: [String] {
            examples().map(\.resultLine) + [Refusal.nothingToAdd.partResultLine]
        }
    }

    /// What the question needs to draw for each choice. A successful full
    /// plan is deliberately not retained while the family reads the screen.
    nonisolated enum Availability: Equatable, Sendable {
        case available
        case refused(Refusal)

        var refusal: Refusal? {
            switch self {
            case .available: nil
            case .refused(let reason): reason
            }
        }
    }

    /// One selected backup and library snapshot. Async work must still have
    /// this identity when it returns before it may update the question or
    /// apply a plan.
    let id: UUID
    let backup: LibrarySnapshot
    let add: Availability
    let replace: Availability
    private let library: LibrarySnapshot
    private let starter: LibrarySnapshot?
    private let restBoard: UUID?

    /// - Parameters:
    ///   - starter: the bundled starter library, so a replace can tell the
    ///     person's own words from untouched starter phrases; without it,
    ///     every word counts as theirs.
    ///   - restBoard: the category Home's rest board shows
    ///     (`SetupRecord.restBoardCategory`), which a replace takes no
    ///     farther under four phrases, and which Add and Replace bring
    ///     back, where it was deleted, with four or not at all
    ///     (`LibraryEdit.plan`).
    ///   - makeID: identities for what the backup brings that clash with
    ///     the library's. Tests pass a predictable one.
    init(
        id: UUID = UUID(),
        backup: LibrarySnapshot,
        library: LibrarySnapshot,
        starter: LibrarySnapshot?,
        restBoard: UUID?,
        makeID: @escaping () -> UUID = { UUID() }
    ) {
        self.id = id
        self.backup = backup
        self.library = library
        self.starter = starter
        self.restBoard = restBoard
        add = Self.availability(
            of: Self.checkNames(Self.planNow(
                .add, backup: backup, library: library, starter: starter, restBoard: restBoard, makeID: makeID
            ), against: library)
        )
        replace = Self.availability(
            of: Self.checkNames(Self.planNow(
                .replace, backup: backup, library: library, starter: starter, restBoard: restBoard, makeID: makeID
            ), against: library)
        )
    }

    private init(
        id: UUID,
        backup: LibrarySnapshot,
        library: LibrarySnapshot,
        starter: LibrarySnapshot?,
        restBoard: UUID?,
        add: Availability,
        replace: Availability
    ) {
        self.id = id
        self.backup = backup
        self.library = library
        self.starter = starter
        self.restBoard = restBoard
        self.add = add
        self.replace = replace
    }

    /// Checks both choices without doing the potentially large import plans
    /// on the main actor. Each full plan is reduced to availability before
    /// the other is built, so the question never retains two plans.
    static func prepare(
        id: UUID = UUID(),
        backup: LibrarySnapshot,
        library: LibrarySnapshot,
        starter: LibrarySnapshot?,
        restBoard: UUID?
    ) async -> RestoreChoices {
        let add = availability(
            of: checkNames(
                await planAway(.add, backup: backup, library: library, starter: starter, restBoard: restBoard),
                against: library
            )
        )
        let replace = availability(
            of: checkNames(
                await planAway(.replace, backup: backup, library: library, starter: starter, restBoard: restBoard),
                against: library
            )
        )
        return RestoreChoices(
            id: id,
            backup: backup,
            library: library,
            starter: starter,
            restBoard: restBoard,
            add: add,
            replace: replace
        )
    }

    /// Rebuilds only the choice the family activated, away from the main
    /// actor. `LibraryEditor.apply` still verifies that the stored library
    /// matches this plan's `before` before making one atomic save.
    func plan(for choice: Choice) async -> Result<LibraryPlan, Refusal> {
        Self.checkNames(
            await Self.planAway(
                choice, backup: backup, library: library, starter: starter, restBoard: restBoard
            ),
            against: library
        )
    }

    /// The synchronous form for pure unit tests and callers already running
    /// away from the UI. App restore screens use `plan(for:)` above.
    func planNow(
        for choice: Choice,
        makeID: () -> UUID = { UUID() }
    ) -> Result<LibraryPlan, Refusal> {
        Self.checkNames(
            Self.planNow(
                choice,
                backup: backup,
                library: library,
                starter: starter,
                restBoard: restBoard,
                makeID: makeID
            ),
            against: library
        )
    }

    /// Decodes and plans one bounded recovery part away from the main actor,
    /// then performs the same Home-name check as ordinary Add. Every
    /// activation plans against the current library and repeats the encoded
    /// size check in `LibraryEdit.plan` before a plan can be saved.
    static func planRecoveryPart(
        _ part: Int,
        from recovery: RecoveryRestore,
        library: LibrarySnapshot,
        restBoard: UUID?
    ) async -> Result<LibraryPlan, Refusal> {
        checkNames(
            await planRecoveryPartAway(
                part,
                recovery: recovery,
                library: library,
                restBoard: restBoard
            ),
            against: library
        )
    }

    /// `@concurrent` is required under approachable concurrency: without it,
    /// this nonisolated async function would inherit the main actor that
    /// awaits it and restore planning could still freeze the question.
    @concurrent
    nonisolated private static func planAway(
        _ choice: Choice,
        backup: LibrarySnapshot,
        library: LibrarySnapshot,
        starter: LibrarySnapshot?,
        restBoard: UUID?
    ) async -> Result<LibraryPlan, Refusal> {
        planNow(
            choice,
            backup: backup,
            library: library,
            starter: starter,
            restBoard: restBoard,
            makeID: { UUID() }
        )
    }

    nonisolated private static func planNow(
        _ choice: Choice,
        backup: LibrarySnapshot,
        library: LibrarySnapshot,
        starter: LibrarySnapshot?,
        restBoard: UUID?,
        makeID: () -> UUID
    ) -> Result<LibraryPlan, Refusal> {
        if let refusal = metadataRefusal(in: backup) {
            return .failure(refusal)
        }
        return switch choice {
        case .add:
            checkEdit(LibraryEdit.merge(backup), in: library, starter: starter, restBoard: restBoard, makeID: makeID).flatMap { plan in
                plan.changes.isEmpty ? .failure(.nothingToAdd) : .success(plan)
            }
        case .replace:
            checkEdit(LibraryEdit.replace(backup), in: library, starter: starter, restBoard: restBoard, makeID: makeID).flatMap { plan in
                if plan.needsSafetyCopy { return .failure(.wouldRemoveOwnWords) }
                return plan.changes.isEmpty ? .failure(.alreadyTheSame) : .success(plan)
            }
        }
    }

    @concurrent
    nonisolated private static func planRecoveryPartAway(
        _ part: Int,
        recovery: RecoveryRestore,
        library: LibrarySnapshot,
        restBoard: UUID?
    ) async -> Result<LibraryPlan, Refusal> {
        let incoming: LibrarySnapshot
        do {
            incoming = try recovery.backup.part(at: part, matching: recovery.identities).snapshot
        } catch BackupDecodeError.categoryNameTooLong {
            return .failure(.categoryNameTooLong)
        } catch BackupDecodeError.phraseTooLong {
            return .failure(.phraseTooLong)
        } catch {
            return .failure(.damagedBackup)
        }
        if let refusal = metadataRefusal(in: incoming) {
            return .failure(refusal)
        }
        return checkEdit(
            .recover(incoming, baseline: recovery.baseline),
            in: library,
            starter: nil,
            restBoard: restBoard,
            makeID: { UUID() }
        ).flatMap { plan in
            plan.changes.isEmpty ? .failure(.nothingToAdd) : .success(plan)
        }
    }

    private static func availability(of plan: Result<LibraryPlan, Refusal>) -> Availability {
        switch plan {
        case .success: .available
        case .failure(let refusal): .refused(refusal)
        }
    }

    nonisolated private static func checkEdit(
        _ edit: LibraryEdit, in library: LibrarySnapshot, starter: LibrarySnapshot?, restBoard: UUID?, makeID: () -> UUID
    ) -> Result<LibraryPlan, Refusal> {
        let plan: LibraryPlan
        do {
            plan = try edit.plan(in: library, starter: starter, restBoard: restBoard, makeID: makeID)
        } catch {
            return .failure(.rejected(error))
        }
        return .success(plan)
    }

    /// Rejects metadata that cannot safely become a Home or Library label.
    /// This check runs on the concurrent planner before any
    /// attacker-sized value can reach main-actor hashing or font lookup.
    nonisolated private static func metadataRefusal(in backup: LibrarySnapshot) -> Refusal? {
        if backup.hasOverlongPhrase { return .rejected(.phraseTooLong) }
        if backup.hasOverlongCategoryName {
            return .categoryNameTooLong
        }
        if backup.hasOverlongSymbolName {
            return .symbolNameTooLong
        }
        return nil
    }

    /// Font measurement stays on the main actor. Import construction,
    /// matching, rule checks and change counting have already finished on
    /// the concurrent pool; this checks only the bounded resulting names.
    private static func checkNames(
        _ result: Result<LibraryPlan, Refusal>,
        against library: LibrarySnapshot
    ) -> Result<LibraryPlan, Refusal> {
        guard case .success(let plan) = result else { return result }
        let names = Set(library.categories.compactMap { category in
            LibraryRules.categoryNameFits(category.name) ? category.name : nil
        })
        let newNames = plan.after.categories.compactMap { category -> String? in
            guard !category.isEmergency,
                  LibraryRules.categoryNameFits(category.name),
                  !names.contains(category.name)
            else { return nil }
            return category.name
        }
        for name in newNames {
            if let word = HomeWordRoom.wordsTooWide(inCategoryName: name).first {
                return .failure(.nameTooWide(word))
            }
        }
        return .success(plan)
    }
}
