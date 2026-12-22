import AVFoundation

/// Names one request to the synthesizer. The speech service hands out a new
/// token for every utterance, in increasing order, so a late report for an
/// earlier utterance can never be mistaken for the current one. The reference
/// app keyed utterances by `ObjectIdentifier`, which the system may reuse
/// once an utterance is freed.
nonisolated struct UtteranceToken: Hashable, Sendable {
    let rawValue: UInt64
}

/// One utterance, as the speech service asks for it.
nonisolated struct SpeechRequest: Equatable, Sendable {
    let token: UtteranceToken
    let text: String
    let rate: Float
    /// Nil lets the system choose its default voice: speaking is never
    /// blocked because a voice is missing.
    let voiceIdentifier: String?
}

/// What the synthesizer reported about an utterance.
nonisolated enum SpeechSynthesisEvent: Equatable, Sendable {
    /// It began speaking the utterance: Apple documents this report as the
    /// moment speech begins. `instant` is when the report arrived, taken
    /// before it crossed to the main actor. An utterance that sends neither
    /// this nor a word report by `SpokenUtteranceTracker.startLimit` is
    /// treated as one that will not be heard (docs/DECISIONS.md, "A phrase
    /// that does not start").
    case started(at: ContinuousClock.Instant)
    /// It is about to speak the text up to `offset`: the end of the unit
    /// (generally a word) it reported, in UTF-16 units of the utterance's
    /// text, which is what `NSRange` counts. `instant` is when the report
    /// arrived, taken before it crossed to the main actor.
    case willSpeak(through: Int, at: ContinuousClock.Instant)
    case finished(at: ContinuousClock.Instant)
    case cancelled
    /// It paused the utterance. Brickson never pauses speech (it stops
    /// it), so this is never Brickson's own doing. Logged only, until a
    /// device check shows when the system sends it (docs/DECISIONS.md, "A
    /// phrase the system cuts off", *Pause and carry-on reports are logged,
    /// not acted on yet*). `instant` is when the report arrived, taken
    /// before it crossed to the main actor, so the log can say how long it
    /// waited there.
    case paused(at: ContinuousClock.Instant)
    /// It carried on speaking the utterance after a pause. Logged only, as
    /// `paused` is; `instant` likewise.
    case continued(at: ContinuousClock.Instant)
}

/// The speech service's view of `AVSpeechSynthesizer`, as a seam so tests can
/// report progress, finishes and cancels in any order without real speech.
@MainActor
protocol SpeechSynthesizing: AnyObject {
    /// True while an utterance is queued or speaking, including while paused.
    var isSpeaking: Bool { get }
    var isPaused: Bool { get }
    /// Every report for a request, delivered on the main actor.
    var onEvent: (@MainActor (UtteranceToken, SpeechSynthesisEvent) -> Void)? { get set }
    func speak(_ request: SpeechRequest)
    func stopSpeakingImmediately()
}

/// The real synthesizer. It keeps only the utterance most recently handed to
/// it, and reports an event only when the utterance in the report is that
/// very object (compared with `===`), so a report for an earlier utterance is
/// dropped rather than misread.
@MainActor
final class SystemSpeechSynthesizer: SpeechSynthesizing {
    var onEvent: (@MainActor (UtteranceToken, SpeechSynthesisEvent) -> Void)?

    private let synthesizer = AVSpeechSynthesizer()
    private let events = SpeechSynthesizerEvents()
    private var current: (utterance: AVSpeechUtterance, token: UtteranceToken)?

    init() {
        // Speak through the app's own audio session, which
        // `AudioSessionCoordinator` sets to `.playback` so speech is heard
        // with the silent switch on. This is the default; it is set here so
        // a change to it is a visible decision.
        synthesizer.usesApplicationAudioSession = true
        synthesizer.delegate = events
        events.onEvent = { [weak self] utterance, event in
            self?.receive(event, for: utterance)
        }
    }

    var isSpeaking: Bool { synthesizer.isSpeaking }
    var isPaused: Bool { synthesizer.isPaused }

    func speak(_ request: SpeechRequest) {
        let utterance = AVSpeechUtterance(string: request.text)
        utterance.rate = request.rate
        utterance.voice = request.voiceIdentifier.flatMap { AVSpeechSynthesisVoice(identifier: $0) }
        current = (utterance, request.token)
        synthesizer.speak(utterance)
    }

    func stopSpeakingImmediately() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    private func receive(_ event: SpeechSynthesisEvent, for utterance: AVSpeechUtterance) {
        guard let current, current.utterance === utterance else { return }
        onEvent?(current.token, event)
    }
}

/// Forwards the synthesizer's callbacks, which carry no thread guarantee,
/// onto the main actor together with the utterance itself. Internal, not
/// private, so `OffMainThreadCallbackTests` can call each method from a
/// background thread.
@MainActor
final class SpeechSynthesizerEvents: NSObject, AVSpeechSynthesizerDelegate {
    var onEvent: (@MainActor (AVSpeechUtterance, SpeechSynthesisEvent) -> Void)?

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didStart utterance: AVSpeechUtterance
    ) {
        forward(utterance, .started(at: ContinuousClock.now))
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        willSpeakRangeOfSpeechString characterRange: NSRange,
        utterance: AVSpeechUtterance
    ) {
        // Take the time before hopping actors, so a delayed callback cannot
        // make a stalled synthesizer look as if it just made progress.
        // Monotonic time, never `Date` (docs/LESSONS.md, "Timers use
        // ContinuousClock").
        let instant = ContinuousClock.now
        let end = characterRange.location + characterRange.length
        forward(utterance, .willSpeak(through: end, at: instant))
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        forward(utterance, .finished(at: ContinuousClock.now))
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        forward(utterance, .cancelled)
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didPause utterance: AVSpeechUtterance
    ) {
        forward(utterance, .paused(at: ContinuousClock.now))
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didContinue utterance: AVSpeechUtterance
    ) {
        forward(utterance, .continued(at: ContinuousClock.now))
    }

    private nonisolated func forward(_ utterance: AVSpeechUtterance, _ event: SpeechSynthesisEvent) {
        let reference = UtteranceReference(utterance: utterance)
        // The main queue runs blocks in the order they were submitted;
        // separate Tasks make no such promise. A finish must never overtake
        // the progress report sent before it, or a phrase cut off just
        // after its last report would read as complete
        // (docs/DECISIONS.md, "A phrase the system cuts off").
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated {
                self?.onEvent?(reference.utterance, event)
            }
        }
    }
}

/// Carries an utterance across to the main actor, where it is only compared
/// by identity and never read or changed, so sharing it is safe.
private nonisolated struct UtteranceReference: @unchecked Sendable {
    let utterance: AVSpeechUtterance
}

/// The installed voices, as a seam so tests can make a chosen voice
/// disappear between the list being read and the phrase being spoken, and
/// hold the list back as a slow voice service does.
@MainActor
protocol SpeechVoiceCatalog {
    /// Reads the installed voices and hands them to `deliver` on the main
    /// actor, without ever making the main thread wait for them: the
    /// system's voice service took more than a minute to answer its first
    /// request on simulators that had just started (docs/DECISIONS.md, "The
    /// voice list never holds up launch"). The answer may come at once or
    /// much later.
    func readInstalledVoices(then deliver: @escaping @MainActor ([VoiceDescriptor]) -> Void)
    /// Whether a listed voice still loads. Asked only while a list is
    /// held, so the voice service has already answered once.
    func voiceIsAvailable(identifier: String) -> Bool
}

struct SystemVoiceCatalog: SpeechVoiceCatalog {
    /// What reads the list: the system's voice service, unless a test
    /// gives a stand-in to see where it runs or to hold it
    /// (`OffMainThreadCallbackTests`).
    private let read: @Sendable () -> [VoiceDescriptor]

    init(read: @escaping @Sendable () -> [VoiceDescriptor] = { SystemVoiceCatalog.systemVoices() }) {
        self.read = read
    }

    func readInstalledVoices(then deliver: @escaping @MainActor ([VoiceDescriptor]) -> Void) {
        let read = self.read
        Task {
            let voices = await Self.readOnTheVoiceQueue(read)
            deliver(voices)
        }
    }

    /// The list's own queue, so the read runs outside every thread Swift
    /// concurrency runs tasks on. Serial, so two reads would wait in turn
    /// rather than hold two threads; the speech service keeps only one
    /// read out at a time anyway (`SpeechService.refreshVoices()`).
    /// User-initiated, the priority the read had as a task started from the
    /// main thread, so the list arrives as soon as before.
    private nonisolated static let voiceQueue = DispatchQueue(label: "Brickson.SystemVoiceCatalog", qos: .userInitiated)

    /// Runs `read` on `voiceQueue` and resumes the caller with the list.
    /// Inside `AVSpeechSynthesisVoice.speechVoices()`, iOS's speech
    /// framework fetches the list on an executor of its own and blocks the
    /// thread that asked on a semaphore until it answers, which took more
    /// than a minute on CI simulators that had just started. From inside a
    /// task, that thread is one of the few Swift concurrency runs every
    /// task on: the framework logs "unsafeForcedSync called from Swift
    /// Concurrent context", and enough such waits at once would leave no
    /// thread for other tasks. The framework has no asynchronous list, and
    /// Apple's answer for a blocking call is a Dispatch queue whose work
    /// resumes the task through a continuation (docs/DECISIONS.md, "The
    /// voice list never holds up launch"). The caller is suspended, not
    /// blocked, while it waits, and nothing a person does waits for the
    /// list: a phrase spoken during a read uses the system voice
    /// (`SpeechService`).
    nonisolated static func readOnTheVoiceQueue(
        _ read: @escaping @Sendable () -> [VoiceDescriptor]
    ) async -> [VoiceDescriptor] {
        await withCheckedContinuation { continuation in
            voiceQueue.async {
                continuation.resume(returning: read())
            }
        }
    }

    nonisolated static func systemVoices() -> [VoiceDescriptor] {
        AVSpeechSynthesisVoice.speechVoices().map(VoiceDescriptor.init)
    }

    func voiceIsAvailable(identifier: String) -> Bool {
        AVSpeechSynthesisVoice(identifier: identifier) != nil
    }
}

/// Permission to use the person's Personal Voice, as a seam so tests can
/// answer the question whenever, and from whichever thread, they like.
@MainActor
protocol PersonalVoiceAuthorizing {
    /// What the system reports now, read fresh each time: the person can
    /// change it in the Settings app while Brickson waits.
    var status: AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus { get }
    /// Asks. The system shows its question only the first time; afterwards
    /// it answers with the current status. The completion may arrive on any
    /// thread.
    func requestAuthorization(
        _ completion: @escaping @Sendable (AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus) -> Void
    )
}

struct SystemPersonalVoice: PersonalVoiceAuthorizing {
    var status: AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus {
        AVSpeechSynthesizer.personalVoiceAuthorizationStatus
    }

    func requestAuthorization(
        _ completion: @escaping @Sendable (AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus) -> Void
    ) {
        AVSpeechSynthesizer.requestPersonalVoiceAuthorization(completionHandler: Self.forwardingAnswer(to: completion))
    }

    /// The closure the system calls with its answer, from an arbitrary
    /// queue. Built in a nonisolated method and @Sendable, so it never
    /// inherits main-actor isolation (docs/LESSONS.md, "Closures a framework
    /// may call off the main thread"), and internal so
    /// `OffMainThreadCallbackTests` calls this same closure from a
    /// background thread.
    nonisolated static func forwardingAnswer(
        to completion: @escaping @Sendable (AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus) -> Void
    ) -> @Sendable (AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus) -> Void {
        { status in completion(status) }
    }
}

/// A Personal Voice permission that has not been asked yet and gives one
/// fixed answer when it is, so UI tests reach the Voice screen's Ask button
/// and its answer without the system's question
/// (`--personal-voice=stand-in-refuses`, `LaunchOptions`). Like the system,
/// it changes its status before it answers, and answers off the main
/// thread. Only debug builds read the launch argument that chooses it.
final class StandInPersonalVoice: PersonalVoiceAuthorizing {
    private(set) var status: AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus = .notDetermined
    let answer: AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus

    init(answer: AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus) {
        self.answer = answer
    }

    func requestAuthorization(
        _ completion: @escaping @Sendable (AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus) -> Void
    ) {
        status = answer
        let answer = answer
        Task.detached {
            completion(answer)
        }
    }
}

/// Nonisolated, as the types are, so the list is turned into descriptors on
/// the thread that read it (`SystemVoiceCatalog.systemVoices()`).
nonisolated extension VoiceDescriptor {
    init(_ voice: AVSpeechSynthesisVoice) {
        self.init(
            id: voice.identifier,
            name: voice.name,
            languageCode: voice.language,
            quality: VoiceQuality(voice.quality),
            isPersonalVoice: voice.voiceTraits.contains(.isPersonalVoice),
            isNovelty: voice.voiceTraits.contains(.isNoveltyVoice)
        )
    }
}

nonisolated extension VoiceQuality {
    init(_ quality: AVSpeechSynthesisVoiceQuality) {
        switch quality {
        case .premium: self = .premium
        case .enhanced: self = .enhanced
        default: self = .standard
        }
    }
}
