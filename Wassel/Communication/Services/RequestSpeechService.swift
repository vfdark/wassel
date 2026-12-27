import Foundation
import AVFoundation

@MainActor
final class RequestSpeechService: NSObject, AVSpeechSynthesizerDelegate {
    var onSpeakingChange: ((Bool) -> Void)?

    private let synthesizer = AVSpeechSynthesizer()
    private var activeUtterance: AVSpeechUtterance?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    // Speech output does not require microphone permission.
    func toggleSpeech(for text: String) throws {
        if activeUtterance != nil {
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
        activeUtterance = utterance
        onSpeakingChange?(true)
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        finishSpeaking()
    }

    private func finishSpeaking() {
        guard activeUtterance != nil else { return }
        activeUtterance = nil
        onSpeakingChange?(false)
        try? AVAudioSession.sharedInstance().setActive(
            false, options: [.notifyOthersOnDeactivation]
        )
    }

    // Use the reported utterance to finish playback. The synthesizer's speaking
    // flag can still be true while it delivers a completion callback.
    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        scheduleCompletion(for: ObjectIdentifier(utterance))
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        scheduleCompletion(for: ObjectIdentifier(utterance))
    }

    nonisolated private func scheduleCompletion(for utteranceID: ObjectIdentifier) {
        Task { @MainActor [weak self] in
            guard let self, let active = self.activeUtterance,
                  ObjectIdentifier(active) == utteranceID else { return }
            self.finishSpeaking()
        }
    }
}
