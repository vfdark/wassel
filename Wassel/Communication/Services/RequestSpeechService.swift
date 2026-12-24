import Foundation
import AVFoundation

@MainActor
final class RequestSpeechService: NSObject, AVSpeechSynthesizerDelegate {
    var onSpeakingChange: ((Bool) -> Void)?

    private let synthesizer = AVSpeechSynthesizer()
    private var isSpeaking = false

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    // Speech output does not require microphone permission.
    func toggleSpeech(for text: String) throws {
        if isSpeaking {
            stop()
            return
        }
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try audioSession.setActive(true)

        // Use an Arabic system voice without requesting a personal voice.
        let utterance = AVSpeechUtterance(string: cleaned)
        utterance.voice = AVSpeechSynthesisVoice(language: "ar-SA")
            ?? AVSpeechSynthesisVoice(language: "ar")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        isSpeaking = true
        onSpeakingChange?(true)
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        finishSpeaking()
    }

    private func finishSpeaking() {
        // A late delegate callback must not deactivate a new microphone session.
        guard isSpeaking else { return }
        isSpeaking = false
        onSpeakingChange?(false)
        try? AVAudioSession.sharedInstance().setActive(
            false, options: [.notifyOthersOnDeactivation]
        )
    }

    // Delegate callbacks may arrive outside the main actor.
    // Do not transfer the AVFoundation callback arguments into the Task.
    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        Task { @MainActor [weak self] in
            guard let self, !self.synthesizer.isSpeaking else { return }
            self.finishSpeaking()
        }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        Task { @MainActor [weak self] in
            guard let self, !self.synthesizer.isSpeaking else { return }
            self.finishSpeaking()
        }
    }
}
