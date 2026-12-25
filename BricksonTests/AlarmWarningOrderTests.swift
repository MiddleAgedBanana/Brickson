import Testing

@testable import Brickson

/// When an alarm's warning ("Alert stopped", "Alert failed") leads the one
/// status line, and when a newer sound problem takes it (docs/DECISIONS.md,
/// "Get Attention and Stop on Home", *A newer sound problem takes the
/// line*). Each test drives the real speech engine, alarm, session and
/// monitor around fakes, and names the change that would make it fail.
@MainActor
struct AlarmWarningOrderTests {
    /// How an alarm comes to show its warning.
    enum AlarmProblem: CaseIterable {
        case failedToStart, stoppedByACall, stoppedByAnError, wentQuiet

        var warning: HomeAudioIssue {
            switch self {
            case .failedToStart: .attentionAlertFailed
            case .stoppedByACall, .stoppedByAnError, .wentQuiet: .attentionAlertStopped
            }
        }

        /// Chooses Get Attention and makes it go wrong.
        @MainActor
        func happen(to harness: AudioHarness) {
            switch self {
            case .failedToStart:
                harness.tones.queue = [nil]
                harness.attention.start()
            case .stoppedByACall:
                harness.attention.start()
                harness.notifications.interruptionBegan()
            case .stoppedByAnError:
                harness.attention.start()
                harness.tones.latest?.send(.unexpectedFinish)
            case .wentQuiet:
                harness.attention.start()
                harness.tones.latest?.goQuietWithoutReporting()
                harness.attention.checkHealth()
            }
        }
    }

    // MARK: The alarm's warning leads

    /// Someone who called for help must be able to see that the call has
    /// stopped, however much they say afterwards, while nothing newer is
    /// wrong. Fails if speaking clears the warning or hides it.
    @Test(arguments: AlarmProblem.allCases)
    func speakingNeverClearsTheAlarmsWarning(problem: AlarmProblem) {
        let harness = AudioHarness()
        problem.happen(to: harness)
        #expect(harness.issue == problem.warning)

        harness.speech.speak("Please come here.")
        #expect(harness.issue == problem.warning)

        harness.synthesizer.finish()
        #expect(harness.issue == problem.warning)
    }

    /// One call stops the alarm and the phrase over it. The call for help
    /// comes first, however late the phrase's own cancel arrives. Fails if a
    /// cut-off phrase leads just because it is there.
    @Test(arguments: [false, true])
    func oneInterruptionOfBothNamesTheAlarm(theCancelComesFirst: Bool) {
        let harness = AudioHarness()
        harness.attention.start()
        harness.speech.speak("Please come here.")
        let synthesizer = harness.synthesizer

        if theCancelComesFirst { synthesizer.cancel() }
        harness.notifications.interruptionBegan()
        if !theCancelComesFirst { synthesizer.cancel() }

        #expect(harness.speech.speechInterruptionState == .stoppedUnexpectedly)
        #expect(harness.issue == .attentionAlertStopped)
    }

    /// The alarm that goes wrong again after the person has spoken is the
    /// newest problem again, whichever way it goes wrong. Fails if what was
    /// newer than the last failure is still counted against this one, or if
    /// one way of stopping is not noticed.
    @Test(arguments: AlarmProblem.allCases)
    func aNewAlarmProblemLeadsAgain(problem: AlarmProblem) {
        let harness = AudioHarness()
        AlarmProblem.stoppedByACall.happen(to: harness)
        harness.audioSession.refusesActivation = true
        harness.speech.speak("Please come here.")
        #expect(harness.issue == .audioSessionUnavailable)

        problem.happen(to: harness)

        #expect(harness.issue == problem.warning)
    }

    // MARK: A newer problem takes the line

    /// Hours after a call stopped the alarm, the next call cuts off a
    /// phrase: the line names Again, not the old alarm, and the alarm's
    /// warning is back once the phrase is said. That second call finds the
    /// alarm already stopped, so it must not count as a new alarm problem.
    /// Typing and Settings say the same in their own words. Fails if the
    /// alarm's warning always leads, or any interruption makes it new again.
    @Test(arguments: AlarmProblem.allCases)
    func aLaterPhraseCutOffTakesTheLine(problem: AlarmProblem) {
        let harness = AudioHarness()
        problem.happen(to: harness)
        harness.speech.speak("Please come here.")

        harness.notifications.interruptionBegan()
        #expect(harness.issue == .speechStopped)
        #expect(harness.issue(recovery: .showPhrasesThenRepeat) == .typedSpeechStopped)
        #expect(harness.issue(recovery: .dismissThenRepeat) == .modalSpeechStopped)

        harness.speech.repeatLast()
        #expect(harness.issue == problem.warning)
        #expect(harness.issue(recovery: .showPhrasesThenRepeat) == problem.warning)
        #expect(harness.issue(recovery: .dismissThenRepeat) == .modalAttentionAlertSilent)
    }

    /// A phrase chosen while another still speaks counts too, though speech
    /// never lets go of the audio session between them. Fails if only a
    /// phrase that takes a fresh hold on the session is noticed.
    @Test func aPhraseThatReplacesAnotherIsNoticed() {
        let harness = AudioHarness()
        harness.speech.speak("Please come here.")
        AlarmProblem.failedToStart.happen(to: harness)
        harness.speech.speak("Water, please.")

        harness.notifications.interruptionBegan()

        #expect(harness.issue == .speechStopped)
    }

    /// The phrase after the alarm's problem cannot reach the speaker at
    /// all: the line says so, until one can. Fails if "Audio failed" waits
    /// behind the alarm's warning.
    @Test(arguments: AlarmProblem.allCases)
    func aLaterPhraseThatCannotPlayTakesTheLine(problem: AlarmProblem) {
        let harness = AudioHarness()
        problem.happen(to: harness)

        harness.audioSession.refusesActivation = true
        harness.speech.speak("Please come here.")
        #expect(harness.issue == .audioSessionUnavailable)

        harness.audioSession.refusesActivation = false
        harness.speech.repeatLast()
        harness.synthesizer.finish()
        harness.speech.repeatLast()
        #expect(harness.issue == problem.warning)
    }

    /// A voice sample in Settings that cannot reach the speaker counts as a
    /// phrase does: the line at the foot of Settings says so. Fails if only
    /// phrases and Again count as speaking.
    @Test func aLaterVoiceSampleThatCannotPlayTakesTheLine() {
        let harness = AudioHarness()
        AlarmProblem.stoppedByACall.happen(to: harness)
        #expect(harness.issue(recovery: .dismissThenRepeat) == .modalAttentionAlertSilent)

        harness.audioSession.refusesActivation = true
        harness.speech.preview(from: .previewVoice)

        #expect(harness.issue(recovery: .dismissThenRepeat) == .audioSessionUnavailable)
    }

    /// Several newer problems at once show in the order used without an
    /// alarm, each once the one before is over: the phrase cut off, the
    /// session that cannot start, the low volume, and then the alarm. Fails
    /// if any two of them change places.
    @Test func severalNewerProblemsKeepTheirOrder() {
        let volume = TestVolume(0.6)
        let harness = AudioHarness(readOutputVolume: { volume.value })
        AlarmProblem.stoppedByACall.happen(to: harness)
        harness.speech.speak("Please come here.")
        volume.value = 0.1
        harness.notifications.mediaServicesReset()
        #expect(harness.issue == .speechStopped)

        harness.audioSession.refusesActivation = true
        harness.speech.repeatLast()
        #expect(harness.issue == .audioSessionUnavailable)

        harness.audioSession.refusesActivation = false
        harness.speech.speak("Water, please.")
        #expect(harness.issue == .lowOutputVolume)

        volume.value = 0.6
        harness.safety.refreshOutputVolume()
        #expect(harness.issue == .attentionAlertStopped)
    }

    // MARK: Low volume

    /// Someone turns the volume down after the alarm stopped. The alarm's
    /// warning keeps the line until the person speaks, when a voice nobody
    /// may hear is the newer problem, and comes back once the volume is up.
    /// Fails if low volume always waits, or takes the line from a warning
    /// the person has done nothing since.
    @Test func volumeThatFellAfterTheAlarmTakesTheLineOnceThePersonSpeaks() {
        let volume = TestVolume(0.6)
        let harness = AudioHarness(readOutputVolume: { volume.value })
        AlarmProblem.stoppedByACall.happen(to: harness)

        volume.value = 0.1
        harness.safety.refreshOutputVolume()
        #expect(harness.issue == .attentionAlertStopped)

        harness.speech.speak("Please come here.")
        #expect(harness.issue == .lowOutputVolume)

        volume.value = 0.6
        harness.safety.refreshOutputVolume()
        #expect(harness.issue == .attentionAlertStopped)
    }

    /// Headphones come out while the alarm sounds: the alarm stops, and the
    /// iPad's own speaker is turned low. The volume fell before the alarm
    /// was recorded as stopped, and must still show once the person speaks.
    /// Fails if only a fall after the alarm's problem counts.
    @Test func volumeThatFellAsTheAlarmStoppedShowsOnceThePersonSpeaks() {
        let volume = TestVolume(0.6)
        let harness = AudioHarness(readOutputVolume: { volume.value })
        harness.attention.start()

        volume.value = 0.1
        harness.notifications.routeChanged(.oldDeviceUnavailable)
        #expect(harness.issue == .attentionAlertStopped)

        harness.speech.speak("Please come here.")
        #expect(harness.issue == .lowOutputVolume)
    }

    /// The loud outside speaker of someone who keeps the volume low drops
    /// out, which stops the alarm, and comes back. Each output has a volume
    /// of its own, so the reading goes up and down again though nobody
    /// turned anything down. Fails if any fall since Get Attention counts.
    @Test func anOutsideSpeakerThatComesBackNeverHidesTheAlarmsWarning() {
        let volume = TestVolume(0.1)
        let harness = AudioHarness(readOutputVolume: { volume.value })
        harness.attention.start()

        volume.value = 0.6
        harness.notifications.routeChanged(.oldDeviceUnavailable)
        volume.value = 0.1
        harness.notifications.routeChanged(.newDeviceAvailable)
        harness.speech.speak("Please come here.")

        #expect(harness.issue == .attentionAlertStopped)
    }

    /// Once the volume was low when Get Attention started; this time it was
    /// not, so its fall is news again. Fails if a low volume, once seen,
    /// is remembered past the next Get Attention.
    @Test func everyGetAttentionLooksAtTheVolumeAfresh() {
        let volume = TestVolume(0.1)
        let harness = AudioHarness(readOutputVolume: { volume.value })
        AlarmProblem.stoppedByACall.happen(to: harness)
        volume.value = 0.6
        AlarmProblem.stoppedByACall.happen(to: harness)

        volume.value = 0.1
        harness.speech.speak("Please come here.")

        #expect(harness.issue == .lowOutputVolume)
    }

    /// The volume is turned down before Get Attention is chosen, and taking
    /// the audio session is what brings it to light: iOS's report is still
    /// on its way, or the true volume can be read only once the session is
    /// active. Either way the fall is no newer than the call for help. Fails
    /// if the volume found while taking the session counts as a new fall.
    @Test(arguments: AlarmProblem.allCases, [false, true])
    func aFallFoundWhileStartingTheAlarmIsNotNewer(problem: AlarmProblem, onlyOnceActive: Bool) {
        let volume = TestVolume(0.6)
        let harness = AudioHarness(readOutputVolume: { volume.value })

        if onlyOnceActive {
            harness.audioSession.onActivate = { volume.value = 0.1 }
        } else {
            volume.value = 0.1
        }
        problem.happen(to: harness)
        #expect(harness.issue == problem.warning)
        harness.speech.speak("Please come here.")

        #expect(harness.issue == problem.warning)
    }

    /// Someone whose volume is always low, such as one who speaks through a
    /// loud outside speaker, already saw "Volume low" before the alarm. It
    /// must never hide that their call for help stopped, whether it was low
    /// when Brickson opened or turned down later. Fails if any low volume
    /// takes the line once the person speaks, if a fall before Get Attention
    /// still counts after it, or if their low volume hides a phrase cut off
    /// or "Audio failed" too.
    @Test(arguments: [Float(0.1), 0.6])
    func volumeThatWasAlreadyLowNeverHidesTheAlarmsWarning(volumeAtLaunch: Float) {
        let volume = TestVolume(volumeAtLaunch)
        let harness = AudioHarness(readOutputVolume: { volume.value })
        volume.value = 0.1
        harness.safety.refreshOutputVolume()
        #expect(harness.issue == .lowOutputVolume)
        AlarmProblem.stoppedByACall.happen(to: harness)

        harness.speech.speak("Please come here.")
        #expect(harness.issue == .attentionAlertStopped)

        // Lower still is no news either.
        volume.value = 0.05
        harness.safety.refreshOutputVolume()
        #expect(harness.issue == .attentionAlertStopped)

        // A phrase cut off, or one that cannot play at all, is news to them
        // as to anyone.
        harness.notifications.interruptionBegan()
        #expect(harness.issue == .speechStopped)
        harness.audioSession.refusesActivation = true
        harness.speech.repeatLast()
        #expect(harness.issue == .audioSessionUnavailable)
    }
}

/// The device's volume, as a test sets it.
@MainActor
private final class TestVolume {
    var value: Float

    init(_ value: Float) {
        self.value = value
    }
}
