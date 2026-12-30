import AVFoundation
@preconcurrency import Speech

@MainActor
final class ReplyDictationService {
    private let engine = AVAudioEngine()
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ar-SA"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var activeID: UUID?
    private var hasTap = false
    private var ownsAudio = false
    var onText: ((String) -> Void)?
    var onEnd: ((String?) -> Void)?

    func start() async {
        let id = UUID()
        activeID = id
        let allowed = await AVAudioApplication.requestRecordPermission()
        guard activeID == id else { return }
        guard allowed else {
            cancel("يُرجى السماح لوصل باستخدام الميكروفون من الإعدادات.")
            return
        }
        let status = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
        guard activeID == id else { return }
        guard status == .authorized else {
            cancel("يُرجى السماح بالتعرّف على الكلام من إعدادات الخصوصية والأمان.")
            return
        }
        guard let recognizer, recognizer.isAvailable else {
            cancel("الإملاء العربي غير متاح حاليًا. يُرجى التحقق من الاتصال والمحاولة مجددًا.")
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement)
            try session.setActive(true)
            ownsAudio = true
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else {
                cancel("الميكروفون غير متاح حاليًا.")
                return
            }
            let stream = SFSpeechAudioBufferRecognitionRequest()
            stream.shouldReportPartialResults = true
            stream.taskHint = .dictation
            stream.addsPunctuation = true
            request = stream
            task = recognizer.recognitionTask(with: stream) { @Sendable [weak self] result, error in
                let text = result?.bestTranscription.formattedString
                let final = result?.isFinal == true
                let failed = error != nil
                Task { @MainActor [weak self] in
                    // Ignore late results after sending, leaving or starting another reply.
                    guard let self, self.activeID == id else { return }
                    if let text, !text.isEmpty { self.onText?(text) }
                    if final || failed {
                        self.cancel(failed && !final && self.hasTap
                            ? "توقّف الإملاء. يُرجى التحقق من الميكروفون والاتصال والمحاولة مجددًا." : nil)
                    }
                }
            }
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { @Sendable buffer, _ in
                stream.append(buffer)
            }
            hasTap = true
            engine.prepare()
            try engine.start()
        } catch {
            cancel("تعذّر تشغيل الميكروفون. يُرجى المحاولة مرة أخرى.")
        }
    }

    func finish() {
        guard let id = activeID, hasTap else { cancel(); return }
        releaseInput()
        // Allow the recognizer to deliver the last word after the mic stops.
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard let self, self.activeID == id else { return }
            self.cancel()
        }
    }

    func cancel(_ message: String? = nil) {
        guard activeID != nil else { return }
        activeID = nil
        releaseInput()
        task?.cancel()
        task = nil
        request = nil
        onEnd?(message)
    }

    private func releaseInput() {
        if hasTap {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
            hasTap = false
            request?.endAudio()
        }
        if ownsAudio {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            ownsAudio = false
        }
    }
}
