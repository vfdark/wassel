import Foundation
import Combine

@MainActor
final class ConversationViewModel: ObservableObject {
    let request: String

    @Published var replyDraft = ""
    @Published private(set) var submittedReply: String?
    @Published private(set) var isEditingReply = false
    @Published private(set) var isSpeaking = false
    @Published var notice: String?

    @Published private(set) var isDictating = false
    @Published private(set) var isFinishing = false
    private let dictation = ReplyDictationService()
    private var permissionTask: Task<Void, Never>?
    private let speechService: RequestSpeechService

    init(request: String, initialReply: String? = nil) {
        self.request = request
        self.submittedReply = initialReply
        self.speechService = RequestSpeechService()
        speechService.onSpeakingChange = { [weak self] speaking in
            self?.isSpeaking = speaking
        }
        speechService.onPlaybackError = { [weak self] in
            self?.notice = "تعذّر تشغيل الصوت. يُرجى المحاولة مرة أخرى."
        }
    }

    var showsReplyEditor: Bool {
        submittedReply == nil || isEditingReply
    }

    var canSendReply: Bool {
        !replyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func sendReply() {
        guard canSendReply else { return }
        cancelDictation()
        submittedReply = replyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        replyDraft = ""
        isEditingReply = false
    }

    func editReply() {
        guard let submittedReply else { return }
        replyDraft = submittedReply
        isEditingReply = true
    }

    func toggleDictation() {
        if isDictating {
            isFinishing = true
            dictation.finish()
            return
        }
        speechService.stop()
        let prefix = replyDraft + (replyDraft.last?.isWhitespace == false ? " " : "")
        // Partial results replace the current utterance, not the typed draft.
        dictation.onText = { [weak self] text in self?.replyDraft = prefix + text }
        dictation.onEnd = { [weak self] message in
            self?.isDictating = false
            self?.isFinishing = false
            if let message { self?.notice = message }
        }
        isDictating = true
        permissionTask = Task { [weak self] in
            guard !Task.isCancelled else { return }
            await self?.dictation.start()
        }
    }

    func cancelDictation() {
        permissionTask?.cancel()
        dictation.cancel()
        isDictating = false
        isFinishing = false
    }

    func toggleRequestSpeech() {
        cancelDictation()
        do {
            try speechService.toggleSpeech(for: request)
        } catch {
            notice = "تعذّر تشغيل الصوت. يُرجى المحاولة مرة أخرى."
        }
    }

    func stopSpeech() {
        cancelDictation()
        speechService.stop()
    }
}
