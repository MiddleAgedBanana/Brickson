import Foundation
import SwiftData

/// The Library's screens read and write the stored library through this
/// queue, away from the main thread (docs/DECISIONS.md, "Large libraries
/// stay responsive"). Its steps run one at a time, each whole, in the
/// order they were asked for: a request joins the queue before it first
/// waits, on its caller's actor, and one worker runs the steps in the
/// order they joined. So two requests the main actor makes run in the
/// order it made them, whatever their tasks' priorities, and the later
/// one plans against the library the earlier one left: the last of two
/// quick choices is the one stored. Each step runs through
/// `LibraryEditor`, which makes a fresh context for the step and drops it
/// if the save fails (docs/LESSONS.md, "Never roll back a cascade
/// delete"). Every answer carries the library as stored after the step,
/// whether it can be exported, and the step's place in the queue's order,
/// so no screen reads the store or encodes the library while it draws,
/// and no screen shows an earlier step's library over a later one's.
nonisolated final class LibraryStoreQueue: Sendable {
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

    /// The queue's order: each step takes the next number as it runs,
    /// and steps run in the order they joined.
    nonisolated private struct Steps {
        private(set) var last = 0

        mutating func next() -> Int {
            last += 1
            return last
        }
    }

    /// One step, which the worker runs whole.
    private typealias Job = @Sendable (inout Steps) -> Void

    /// Where requests join, in the order they are made.
    private let jobs: AsyncStream<Job>.Continuation

    init() {
        let (joined, jobs) = AsyncStream.makeStream(of: Job.self)
        self.jobs = jobs
        // The one worker: it runs each step whole, in the order the steps
        // joined, away from the main thread, and ends with the queue.
        Task.detached(priority: .userInitiated) {
            var steps = Steps()
            for await job in joined {
                job(&steps)
            }
        }
    }

    deinit {
        jobs.finish()
    }

    /// The library as stored now.
    nonisolated(nonsending) func read(
        _ container: ModelContainer,
        using read: @escaping Read = LibraryEditor.read
    ) async -> Stored {
        await run { steps in
            Stored(reading: container, using: read, step: steps.next())
        }
    }

    /// Plans `edit` against the library as stored when its turn comes and
    /// writes it in one save, or changes nothing and says why. Nothing
    /// else reaches the store between the read and the save.
    nonisolated(nonsending) func perform(
        _ edit: LibraryEdit,
        in container: ModelContainer,
        starter: LibrarySnapshot?,
        restBoard: UUID?,
        using read: @escaping Read = LibraryEditor.read
    ) async -> Answer {
        await run { steps in
            Self.perform(edit, in: container, starter: starter, restBoard: restBoard, using: read, steps: &steps)
        }
    }

    /// Writes a plan made earlier, such as a restore's, or nothing at all.
    /// `LibraryEditor.apply` refuses it if the store changed since.
    nonisolated(nonsending) func apply(_ plan: LibraryPlan, to container: ModelContainer) async -> Answer {
        await run { steps in
            Self.apply(plan, to: container, steps: &steps)
        }
    }

    /// Joins the queue with `step` before waiting, on the caller's actor,
    /// so requests join in the order the caller made them, and answers
    /// once the worker has run it. The queue lives while this waits, so
    /// the worker is there to run it.
    nonisolated(nonsending) private func run<Value: Sendable>(
        _ step: @escaping @Sendable (inout Steps) -> Value
    ) async -> Value {
        await withCheckedContinuation { answer in
            jobs.yield { steps in
                answer.resume(returning: step(&steps))
            }
        }
    }

    private static func perform(
        _ edit: LibraryEdit,
        in container: ModelContainer,
        starter: LibrarySnapshot?,
        restBoard: UUID?,
        using read: Read,
        steps: inout Steps
    ) -> Answer {
        let stored = Stored(reading: container, using: read, step: steps.next())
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
        return apply(plan, to: container, steps: &steps)
    }

    private static func apply(_ plan: LibraryPlan, to container: ModelContainer, steps: inout Steps) -> Answer {
        do {
            let saved = try LibraryEditor.apply(plan, to: container)
            return Answer(stored: Stored(saved, step: steps.next()), outcome: .saved(plan))
        } catch {
            return Answer(
                stored: Stored(reading: container, using: LibraryEditor.read, step: steps.next()),
                outcome: .refused(error.message)
            )
        }
    }
}
