import Foundation
import AVFoundation

@MainActor
final class RequestSpeechService: NSObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    var onSpeakingChange: ((Bool) -> Void)?
    var onPlaybackError: (() -> Void)?

    private let synthesizer = AVSpeechSynthesizer()
    private let speechEndpoint: URL?
    private var activeUtterance: AVSpeechUtterance?
    private var player: AVAudioPlayer?
    private var loadingTask: Task<Void, Never>?
    private var ownsAudioSession = false

    override init() {
        speechEndpoint = Self.configuredSpeechEndpoint()
        super.init()
        synthesizer.delegate = self
    }

    // Speech output does not require microphone permission.
    func toggleSpeech(for text: String) throws {
        if activeUtterance != nil || player != nil || loadingTask != nil {
            stop()
            return
        }
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        if let speechEndpoint, cleaned.unicodeScalars.count <= 500 {
            loadingTask = Task { [weak self] in
                await self?.playRemoteSpeech(cleaned, endpoint: speechEndpoint)
            }
            onSpeakingChange?(true)
        } else {
            try speakOnDevice(cleaned)
        }
    }

    private static func configuredSpeechEndpoint() -> URL? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "WasselSpeechEndpoint") as? String,
              let url = URL(string: value), let host = url.host, !host.isEmpty else { return nil }
        if url.scheme == "https" { return url }
        #if DEBUG
        if url.scheme == "http", host == "localhost" || host == "127.0.0.1" { return url }
        #endif
        return nil
    }

    private func playRemoteSpeech(_ text: String, endpoint: URL) async {
        do {
            var request = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(["text": text])
            let (data, response) = try await URLSession.shared.data(for: request)
            try Task.checkCancellation()
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  http.mimeType == "audio/mpeg" else { throw URLError(.badServerResponse) }

            let player = try AVAudioPlayer(data: data, fileTypeHint: AVFileType.mp3.rawValue)
            try activateAudioSession()
            player.delegate = self
            guard player.play() else { throw URLError(.cannotDecodeContentData) }
            self.player = player
            loadingTask = nil
        } catch {
            guard !Task.isCancelled else { return }
            do {
                try speakOnDevice(text)
                loadingTask = nil
            } catch {
                stop()
                onPlaybackError?()
            }
        }
    }

    private func activateAudioSession() throws {
        guard !ownsAudioSession else { return }
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try audioSession.setActive(true)
        ownsAudioSession = true
    }

    private func speakOnDevice(_ text: String) throws {
        try activateAudioSession()
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = preferredArabicVoice()
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        activeUtterance = utterance
        onSpeakingChange?(true)
        synthesizer.speak(utterance)
    }

    private func preferredArabicVoice() -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { voice in
            (voice.language == "ar" || voice.language.hasPrefix("ar-"))
                && !voice.voiceTraits.contains(.isPersonalVoice)
        }

        return voices.max { first, second in
            if first.quality != second.quality {
                return first.quality.rawValue < second.quality.rawValue
            }
            return first.language != "ar-SA" && second.language == "ar-SA"
        } ?? AVSpeechSynthesisVoice(language: "ar-SA")
            ?? AVSpeechSynthesisVoice(language: "ar")
    }

    func stop() {
        loadingTask?.cancel()
        player?.stop()
        synthesizer.stopSpeaking(at: .immediate)
        finishSpeaking()
    }

    private func finishSpeaking() {
        guard activeUtterance != nil || player != nil || loadingTask != nil else { return }
        activeUtterance = nil
        player = nil
        loadingTask = nil
        onSpeakingChange?(false)
        guard ownsAudioSession else { return }
        ownsAudioSession = false
        try? AVAudioSession.sharedInstance().setActive(
            false, options: [.notifyOthersOnDeactivation]
        )
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let playerID = ObjectIdentifier(player)
        Task { @MainActor [weak self] in
            guard let self, let current = self.player, ObjectIdentifier(current) == playerID else { return }
            self.finishSpeaking()
            if !flag { self.onPlaybackError?() }
        }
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
