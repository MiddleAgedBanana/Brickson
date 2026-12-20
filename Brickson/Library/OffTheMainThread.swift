import Foundation

/// Work a screen waits for that can take too long for the main thread. In
/// a large library, comparing the names Home's controls answer to
/// (`LibrarySnapshot.sharedNames`) reads every phrase, long enough to hold
/// the screen that asked (docs/DECISIONS.md, "Large libraries stay
/// responsive"). The caller awaits the answer, so what it does next
/// happens in the same order as before, only later.
nonisolated enum OffTheMainThread {
    /// Runs `work` on the concurrent pool and returns its answer.
    /// `@concurrent`, because the project's approachable concurrency would
    /// otherwise run this on its caller's actor, the main one.
    @concurrent
    static func answer<Answer: Sendable>(_ work: @Sendable () -> Answer) async -> Answer {
        work()
    }
}
