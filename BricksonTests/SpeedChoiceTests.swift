import AVFoundation
import Testing
@testable import Brickson

/// Each speed button sets one value, even if dwell fires it again (invariant 10).
@MainActor
struct SpeedChoiceTests {
    private let normal = AVSpeechUtteranceDefaultSpeechRate

    /// These are the actual values already saved by Voice Settings. A new
    /// order, missing button or change in rounding must not go unnoticed.
    @Test func savedRatesSelectTheSameSevenButtons() {
        let choices = SpeedChoice.allCases
        let rates: [Float] = [0.30, 0.35, 0.40, 0.45, 0.50, 0.55, 0.60]
        #expect(choices.map(\.id) == [60, 70, 80, 90, 100, 110, 120])
        #expect(choices.map(\.fraction) == [0.6, 0.7, 0.8, 0.9, 1.0, 1.1, 1.2])
        #expect(choices.map { $0.rate(normal: normal) } == rates)
        #expect(SpeedChoice.normal.rate(normal: normal) == normal)
        for (rate, choice) in zip(rates, choices) {
            #expect(rate >= AVSpeechUtteranceMinimumSpeechRate)
            #expect(rate <= AVSpeechUtteranceMaximumSpeechRate)
            #expect(SpeedChoice.matching(rate, normal: normal) == choice)
            #expect(SpeedChoice.fraction(of: rate, normal: normal) == choice.fraction)
        }
    }

    /// Older rates that have no button must keep their value and label.
    @Test func anOffGridRateIsNamedByItsShareAndKeptUntilAChoiceIsMade() {
        let harness = AudioHarness()
        harness.speech.speechRate = 0.73
        let restored = AudioHarness(settings: harness.settings)
        #expect(restored.speech.speechRate == 0.73)
        #expect(SpeedChoice.matching(restored.speech.speechRate, normal: normal) == nil)
        #expect(SpeedChoice.fraction(of: 0.75, normal: normal) == 1.5)
        #expect(SpeedChoice.fraction(of: 0.73, normal: normal) == 1.46)
    }

    /// A relative step, saving the previous rate, or sampling it before
    /// changing the setting fails at one or both ends of the range.
    @Test(arguments: SpeedChoice.allCases)
    func theChoiceSetsSavesAndSamplesItsOwnRate(_ choice: SpeedChoice) {
        let expected = choice.rate(normal: normal)
        for prior in [AVSpeechUtteranceMinimumSpeechRate, AVSpeechUtteranceMaximumSpeechRate] {
            let harness = AudioHarness()
            harness.speech.speechRate = prior
            harness.speech.chooseSpeed(choice)

            #expect(harness.speech.speechRate == expected)
            #expect(harness.settings.float(forKey: "speechRate") == expected)
            #expect(harness.synthesizer.requests.map(\.rate) == [expected])
            #expect(harness.synthesizer.requests.first?.text == SpeechService.previewSample)
            #expect(harness.speech.lastSpokenText == nil)
        }
    }

    /// A held activation must neither restart an audible sample nor
    /// change the speed when it fires again after the sample ends.
    @Test(arguments: SpeedChoice.allCases)
    func aSpeedChosenAgainAfterItsSampleChangesNothing(_ choice: SpeedChoice) {
        let harness = AudioHarness()
        harness.speech.chooseSpeed(choice)
        harness.speech.chooseSpeed(choice)
        #expect(harness.synthesizer.requests.count == 1)

        harness.synthesizer.finish()
        harness.speech.chooseSpeed(choice)
        let expected = choice.rate(normal: normal)
        #expect(harness.speech.speechRate == expected)
        #expect(harness.synthesizer.requests.map(\.rate) == [expected, expected])
    }

    /// Every pair of different choices must have different sample keys.
    /// A shared key would swallow the second choice while the first plays.
    @Test(arguments: SpeedChoice.allCases)
    func anotherSpeedWhileASamplePlaysTakesEffect(_ first: SpeedChoice) {
        for second in SpeedChoice.allCases where second != first {
            let harness = AudioHarness()
            harness.speech.chooseSpeed(first)
            harness.speech.chooseSpeed(second)
            #expect(harness.speech.speechRate == second.rate(normal: normal))
            #expect(harness.synthesizer.requests.map(\.rate) == [
                first.rate(normal: normal), second.rate(normal: normal),
            ])
        }
    }
}
