import Accessibility
import Foundation

nonisolated enum AttentionAlertState: Equatable, Sendable {
    case idle
    case playing
    case failedToStart
    case stoppedUnexpectedly
}

nonisolated enum SpeechInterruptionState: Equatable {
    case idle
    case stoppedUnexpectedly
}

/// The control that is actually reachable on the surface where an interrupted
/// utterance, or an alarm that failed or stopped, must be recovered. Recovery
/// copy must never direct Voice Control to a button that the current mode has
/// structurally removed: over Home (`dismissThenRepeat`, Settings) neither
/// Again nor Get Attention is on screen.
nonisolated enum SpeechRecoveryAction: Equatable {
    case repeatLast
    case showPhrasesThenRepeat
    case dismissThenRepeat
}

/// Tracks a repeatable utterance that an OS interruption cut short. Keeping
/// this as a value type makes callback ordering and retry behavior testable
/// without depending on simulator speech timing.
nonisolated struct SpeechInterruptionStatus: Equatable {
    private(set) var state: SpeechInterruptionState = .idle
    private(set) var sequence = 0

    /// Use the app's unfinished-utterance bookkeeping: the system may have
    /// already stopped the synthesizer by the time its notification arrives.
    mutating func recordInterruption(repeatableSpeechActive: Bool) {
        guard repeatableSpeechActive else { return }
        state = .stoppedUnexpectedly
        sequence &+= 1
    }

    mutating func recordSpeechAttempt() {
        state = .idle
    }
}

nonisolated enum HomeAudioIssue: CaseIterable, Hashable {
    case attentionAlertFailed
    case attentionAlertStopped
    case speechStopped
    case typedSpeechStopped
    case modalSpeechStopped
    /// The alarm failed or stopped while a screen covers Home, where Get
    /// Attention is not: the way back comes first.
    case modalAttentionAlertSilent
    case audioSessionUnavailable
    case lowOutputVolume

    var compactMessage: String {
        switch self {
        case .attentionAlertFailed:
            String(localized: "Alert failed")
        case .attentionAlertStopped:
            String(localized: "Alert stopped")
        case .speechStopped:
            String(localized: "Stopped — Again")
        case .typedSpeechStopped:
            String(localized: "Stopped: Phrases")
        case .modalSpeechStopped:
            String(localized: "Stopped — Back")
        case .modalAttentionAlertSilent:
            String(localized: "No alert — Back")
        case .audioSessionUnavailable:
            String(localized: "Audio failed")
        case .lowOutputVolume:
            String(localized: "Volume low")
        }
    }

    var announcementUrgency: AudioAnnouncementUrgency {
        switch self {
        case .attentionAlertFailed, .attentionAlertStopped, .speechStopped,
             .typedSpeechStopped, .modalSpeechStopped, .modalAttentionAlertSilent,
             .audioSessionUnavailable:
            .urgent
        case .lowOutputVolume:
            .informational
        }
    }

    var message: String {
        switch self {
        case .attentionAlertFailed:
            String(localized: "Get Attention did not start. Choose it again.")
        case .attentionAlertStopped:
            String(localized: "Get Attention stopped unexpectedly. Choose it again to restart.")
        case .speechStopped:
            String(localized: "Speech stopped unexpectedly. Choose Again to repeat it.")
        case .typedSpeechStopped:
            String(localized: "Speech stopped unexpectedly. Choose Phrases, then choose Again to repeat it.")
        case .modalSpeechStopped:
            String(localized: "Speech stopped unexpectedly. Choose Back until Home appears, then choose Again to repeat it.")
        case .modalAttentionAlertSilent:
            String(localized: "Get Attention is not sounding. Choose Back until Home appears, then choose Get Attention.")
        case .audioSessionUnavailable:
            String(localized: "Audio could not start. Speech and Get Attention may be silent. Try again.")
        case .lowOutputVolume:
            String(localized: "Device volume is very low. Raise it before relying on speech or Get Attention.")
        }
    }

    var systemImage: String {
        switch self {
        case .attentionAlertFailed, .attentionAlertStopped, .modalAttentionAlertSilent:
            "bell.slash.fill"
        case .speechStopped, .typedSpeechStopped, .modalSpeechStopped,
             .audioSessionUnavailable:
            "speaker.slash.fill"
        case .lowOutputVolume:
            "speaker.wave.1.fill"
        }
    }
}

nonisolated enum AudioAnnouncementUrgency: Equatable {
    case informational
    case urgent
}

/// What has happened around the last Get Attention, which decides whether
/// its warning still leads the status line. The warning lasts until Get
/// Attention plays again, which can be hours, so without this it would hide
/// every later sound problem (docs/DECISIONS.md, "Get Attention and Stop on
/// Home", *A newer sound problem takes the line*).
nonisolated struct SinceGetAttention: Equatable, Sendable {
    /// Whether speech (a phrase, Again or a voice sample) was asked for
    /// after the alarm last failed or stopped by itself.
    private(set) var speechWasTried = false
    /// Whether the volume was already very low when Get Attention last
    /// started, or tried to. For someone who always keeps it low, such as
    /// with a loud outside speaker, a low volume is then no news, however
    /// often that speaker drops out and comes back.
    private(set) var volumeWasAlreadyLow = false

    /// `volumeIsLow` is the volume read with the session active, so one
    /// that iOS had not reported before counts as already low.
    mutating func recordAttempt(by holder: AudioSessionHolder, volumeIsLow: Bool) {
        switch holder {
        case .speech: speechWasTried = true
        case .attentionAlert: volumeWasAlreadyLow = volumeIsLow
        }
    }

    mutating func recordAlarmProblem() {
        speechWasTried = false
    }
}

nonisolated struct AudioSafetyPolicy {
    static let lowVolumeThreshold: Float = 0.2

    let attentionState: AttentionAlertState
    let speechInterruptionState: SpeechInterruptionState
    let speechRecoveryAction: SpeechRecoveryAction
    let audioSessionHealthy: Bool
    let outputVolume: Float
    let sinceGetAttention: SinceGetAttention

    init(
        attentionState: AttentionAlertState,
        speechInterruptionState: SpeechInterruptionState = .idle,
        speechRecoveryAction: SpeechRecoveryAction = .repeatLast,
        audioSessionHealthy: Bool,
        outputVolume: Float,
        sinceGetAttention: SinceGetAttention = SinceGetAttention()
    ) {
        self.attentionState = attentionState
        self.speechInterruptionState = speechInterruptionState
        self.speechRecoveryAction = speechRecoveryAction
        self.audioSessionHealthy = audioSessionHealthy
        self.outputVolume = outputVolume
        self.sinceGetAttention = sinceGetAttention
    }

    /// The policy as things stand now, the one way every screen makes it, so
    /// Home and Settings cannot come to show different problems.
    @MainActor
    init(
        attention: AttentionAlertPlayer,
        speech: SpeechService,
        audioSafety: AudioSafetyMonitor,
        recovery: SpeechRecoveryAction
    ) {
        self.init(
            attentionState: attention.state,
            speechInterruptionState: speech.speechInterruptionState,
            speechRecoveryAction: recovery,
            audioSessionHealthy: audioSafety.audioSessionHealthy,
            outputVolume: audioSafety.outputVolume,
            sinceGetAttention: audioSafety.sinceGetAttention
        )
    }

    /// The one problem the status line shows. An alarm that failed or
    /// stopped leads, because someone's call for help is not sounding. Once
    /// the person speaks again, a problem with that newer speech takes the
    /// line, and the alarm's warning is back when nothing newer is wrong.
    var issue: HomeAudioIssue? {
        guard let attentionIssue = Self.attentionIssue(attentionState, recoveryAction: speechRecoveryAction) else {
            return speechIssue ?? ambientIssue
        }
        return newerIssue ?? attentionIssue
    }

    /// A problem with speech asked for since the alarm failed or stopped.
    /// Very low volume counts only if it was not already low when Get
    /// Attention started: for someone whose volume is always low, such as
    /// with an outside speaker, it is no news and must not hide the alarm's
    /// warning.
    private var newerIssue: HomeAudioIssue? {
        guard sinceGetAttention.speechWasTried else { return nil }
        if let speechIssue { return speechIssue }
        if ambientIssue == .lowOutputVolume, sinceGetAttention.volumeWasAlreadyLow { return nil }
        return ambientIssue
    }

    /// The phrase an interruption cut off, naming the way to repeat it.
    private var speechIssue: HomeAudioIssue? {
        guard speechInterruptionState == .stoppedUnexpectedly else { return nil }
        switch speechRecoveryAction {
        case .repeatLast:
            return .speechStopped
        case .showPhrasesThenRepeat:
            return .typedSpeechStopped
        case .dismissThenRepeat:
            return .modalSpeechStopped
        }
    }

    /// The problem with the audio itself, whatever the alarm and speech are
    /// doing: a session that could not start, then a very low volume.
    /// VoiceOver is told these from here rather than from `issue`, so a
    /// warning the line shows first never keeps one from being announced.
    var ambientIssue: HomeAudioIssue? {
        if !audioSessionHealthy {
            return .audioSessionUnavailable
        }
        if outputVolume < Self.lowVolumeThreshold {
            return .lowOutputVolume
        }
        return nil
    }

    /// The warning for an alarm that failed or stopped. Home and typing
    /// show Get Attention, so the warning says to choose it again; a screen
    /// over Home does not, so the warning names Back first.
    static func attentionIssue(
        _ state: AttentionAlertState,
        recoveryAction: SpeechRecoveryAction
    ) -> HomeAudioIssue? {
        switch state {
        case .idle, .playing:
            return nil
        case .failedToStart, .stoppedUnexpectedly:
            guard recoveryAction != .dismissThenRepeat else { return .modalAttentionAlertSilent }
            return state == .failedToStart ? .attentionAlertFailed : .attentionAlertStopped
        }
    }
}

/// What Home's one status line shows: a problem first, because something
/// cannot be heard (invariant 4); otherwise the alarm sounding, which goes
/// on until someone chooses Stop; otherwise speech in progress; otherwise a
/// typed message that cannot be kept (invariant 5), which lasts until the
/// next save and so waits behind what is about sound now
/// (docs/DECISIONS.md, "Typing on Home"); otherwise a change to the phrases
/// refused after the family left the screen that asked, which lasts until
/// the Library says it or a later change saves (`LibraryModel.LateRefusals`).
nonisolated enum HomeStatusLine: Equatable {
    case issue(HomeAudioIssue)
    case sounding
    case speaking
    case draft(DraftIssue)
    case changeNotSaved

    init?(
        issue: HomeAudioIssue?,
        alarmIsSounding: Bool,
        isSpeaking: Bool,
        draftIssue: DraftIssue? = nil,
        changeNotSaved: Bool = false
    ) {
        if let issue {
            self = .issue(issue)
        } else if alarmIsSounding {
            self = .sounding
        } else if isSpeaking {
            self = .speaking
        } else if let draftIssue {
            self = .draft(draftIssue)
        } else if changeNotSaved {
            self = .changeNotSaved
        } else {
            return nil
        }
    }
}

/// Keeps ambient-condition announcements separate from discrete alert failures.
/// `failureSequence` drives the latter so every failed retry is announced even
/// when the alert's state remains `.failedToStart`.
nonisolated enum AudioAnnouncementPolicy {
    static func ambientIssueToAnnounce(_ issue: HomeAudioIssue?) -> HomeAudioIssue? {
        switch issue {
        case .audioSessionUnavailable, .lowOutputVolume:
            issue
        case .attentionAlertFailed, .attentionAlertStopped, .speechStopped,
             .typedSpeechStopped, .modalSpeechStopped, .modalAttentionAlertSilent, nil:
            nil
        }
    }

    static func attentionIssueToAnnounce(
        _ state: AttentionAlertState,
        recoveryAction: SpeechRecoveryAction = .repeatLast
    ) -> HomeAudioIssue? {
        AudioSafetyPolicy.attentionIssue(state, recoveryAction: recoveryAction)
    }

    static func speechIssueToAnnounce(
        _ state: SpeechInterruptionState,
        recoveryAction: SpeechRecoveryAction
    ) -> HomeAudioIssue? {
        switch state {
        case .stoppedUnexpectedly:
            switch recoveryAction {
            case .repeatLast:
                .speechStopped
            case .showPhrasesThenRepeat:
                .typedSpeechStopped
            case .dismissThenRepeat:
                .modalSpeechStopped
            }
        case .idle:
            nil
        }
    }

    /// What VoiceOver says when a warning appears. A warning that only
    /// appears on screen is not heard by someone who is not looking at it,
    /// so Home posts this as an announcement. It is the full sentence, which
    /// names the control to use, not the short text the strip shows. Urgent
    /// failures interrupt whatever VoiceOver is saying and cannot be cut off
    /// (`.high`); low volume waits until VoiceOver has finished (`.low`).
    static func announcement(for issue: HomeAudioIssue) -> AttributedString {
        var announcement = AttributedString(issue.message)
        switch issue.announcementUrgency {
        case .urgent:
            announcement.accessibilitySpeechAnnouncementPriority = .high
        case .informational:
            announcement.accessibilitySpeechAnnouncementPriority = .low
        }
        return announcement
    }
}
