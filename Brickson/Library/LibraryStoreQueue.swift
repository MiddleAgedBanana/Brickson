import Foundation
import SwiftData

/// The Library's screens read and write the stored library through this
/// queue, away from the main thread (docs/DECISIONS.md, "Large libraries
/// stay responsive"). Each step runs whole before the next one starts,
/// and plans a change against the library as stored when its turn comes,
/// so steps that run in another order than asked (an actor does not
/// promise the order) still never undo one another. Each runs through
/// `LibraryEditor`, which makes a fresh context for the step and drops it
/// if the save fails (docs/LESSONS.md,
/// "Never roll back a cascade delete"). Every answer carries the library as
/// stored after the step, whether it can be exported, and the step's place
/// in the queue's order, so no screen reads the store or encodes the
/// library while it draws, and no screen shows an earlier step's library
/// over a later one's.
actor LibraryStoreQueue {
    /// The queue every Settings screen uses, however often Settings opens,
    /// so the store never has two writers.
    static let shared = LibraryStoreQueue()

    /// Reads the stored library. Tests pass one that fails.
    typealias Read = @Sendable (ModelContainer) throws(LibraryEditError) -> LibrarySnapshot

    /// The library as stored after a step.
    nonisolated struct Stored: Equatable, Sendable {
        /// The library, or why it could not be read.
        let library: Result<LibrarySnapshot, LibraryEditError>
        /// Why Export cannot share the library, or nil where it can.
        let exportRefusal: String?
        /// The step's place in the queue's order: a higher step saw the
        /// store later.
        let step: Int

        /// Reads the store with `read` and checks the library as Export
        /// would, on the caller's thread.
        init(reading container: ModelContainer, using read: Read, step: Int) {
            let library: Result<LibrarySnapshot, LibraryEditError>
            do {
                library = .success(try read(container))
            } catch {
                library = .failure(error)
            }
            self.library = library
            exportRefusal = switch library {
            case .success(let read): Self.exportRefusal(of: read)
            case .failure: nil
            }
            self.step = step
        }

        /// A library just read or saved, checked as Export would.
        init(_ library: LibrarySnapshot, step: Int) {
            self.library = .success(library)
            exportRefusal = Self.exportRefusal(of: library)
            self.step = step
        }

        /// Why Export cannot share `library`, or nil where it can: the
        /// backup writer's own check, so Export is dimmed exactly where a
        /// backup could not be made.
        static func exportRefusal(of library: LibrarySnapshot) -> String? {
            do {
                _ = try BackupCodec.encode(library)
                return nil
            } catch let error as BackupEncodeError {
                return error.message
            } catch {
                return String(localized: "A backup couldn't be made. Nothing was saved.")
            }
        }
    }

    /// What a change did, with the library as stored after it.
    nonisolated struct Answer: Equatable, Sendable {
        let stored: Stored
        let outcome: LibraryModel.Outcome
    }

    /// How many steps have run. No step suspends, so each runs whole and
    /// the numbers follow the order the steps ran in.
    private var steps = 0

    private func nextStep() -> Int {
        steps += 1
        return steps
    }

    /// The library as stored now.
    func read(_ container: ModelContainer, using read: Read = LibraryEditor.read) -> Stored {
        Stored(reading: container, using: read, step: nextStep())
    }

    /// Plans `edit` against the library as stored now and writes it in one
    /// save, or changes nothing and says why. Nothing else reaches the
    /// store between the read and the save.
    func perform(
        _ edit: LibraryEdit,
        in container: ModelContainer,
        starter: LibrarySnapshot?,
        restBoard: UUID?,
        using read: Read = LibraryEditor.read
    ) -> Answer {
        let stored = Stored(reading: container, using: read, step: nextStep())
        let library: LibrarySnapshot
        switch stored.library {
        case .success(let read):
            library = read
        case .failure(let error):
            return Answer(stored: stored, outcome: .refused(error.message))
        }
        let plan: LibraryPlan
        do {
            plan = try edit.plan(in: library, starter: starter, restBoard: restBoard)
        } catch {
            return Answer(stored: stored, outcome: .refused(error.message))
        }
        return apply(plan, to: container)
    }

    /// Writes a plan made earlier, such as a restore's, or nothing at all.
    /// `LibraryEditor.apply` refuses it if the store changed since.
    func apply(_ plan: LibraryPlan, to container: ModelContainer) -> Answer {
        do {
            let saved = try LibraryEditor.apply(plan, to: container)
            return Answer(stored: Stored(saved, step: nextStep()), outcome: .saved(plan))
        } catch {
            return Answer(
                stored: Stored(reading: container, using: LibraryEditor.read, step: nextStep()),
                outcome: .refused(error.message)
            )
        }
    }
}
