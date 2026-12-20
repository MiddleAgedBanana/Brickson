import Foundation
import Testing
@testable import Brickson

/// Work a screen waits for runs away from the main thread
/// (docs/DECISIONS.md, "Large libraries stay responsive").
struct OffTheMainThreadTests {
    /// The test asks from the main thread, so work that ran where it was
    /// asked would be seen. Fails if `OffTheMainThread.answer` loses
    /// `@concurrent` and runs on its caller's actor.
    @Test func workRunsAwayFromTheMainThread() async {
        #expect(Self.isOnMainThread())
        let ranOnMain = await OffTheMainThread.answer { Thread.isMainThread }
        #expect(!ranOnMain)
        #expect(Self.isOnMainThread())
    }

    private nonisolated static func isOnMainThread() -> Bool {
        Thread.isMainThread
    }
}
