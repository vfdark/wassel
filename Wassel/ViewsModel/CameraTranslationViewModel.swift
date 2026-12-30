import Foundation
import Combine
import AVFoundation

@MainActor
final class CameraTranslationViewModel: ObservableObject {
    enum CameraStatus: Equatable {
        case idle
        case requestingPermission
        case starting
        case running
        case denied
        case restricted
        case failed(String)
    }

    let cameraService: CameraService
    private let recognition: LiveRecognitionManager
    private var subscriptions: Set<AnyCancellable> = []
    private var selectedSigns: [String] = []
    private var textBeforeSigns = ""
    private var translationRevision = 0
    @Published private(set) var predictedSigns: [String] = []
    @Published private(set) var suggestedSigns: [String] = []
    @Published private(set) var recognitionIsReady = false
    @Published private(set) var recognitionFailed = false
    // True while the pose extractor sees hands, i.e. a sign is being captured.
    @Published private(set) var handsInView = false
    @Published private(set) var isApplyingPrediction = false
    @Published private(set) var cameraStatus: CameraStatus = .idle
    @Published private(set) var isFrontCamera = true
    @Published private(set) var isSwitchingCamera = false
    @Published private(set) var cameraActionError: String?
    private var cameraTask: Task<Void, Never>?

    @Published private(set) var recognizedText: String
    @Published private(set) var canUndoReset = false

    private var textBeforeReset: String?
    private var undoExpiryTask: Task<Void, Never>?

    init(initialText: String = "") {
        self.recognizedText = initialText
        let recognition = LiveRecognitionManager()
        self.recognition = recognition
        self.cameraService = CameraService { [weak recognition] frame in
            recognition?.processFrame(frame)
        }
        recognition.$recognizedWords.sink { [weak self] in self?.predictedSigns = $0 }
            .store(in: &subscriptions)
        recognition.$suggestions.sink { [weak self] in self?.suggestedSigns = $0 }
            .store(in: &subscriptions)
        recognition.$isReady.sink { [weak self] in self?.recognitionIsReady = $0 }
            .store(in: &subscriptions)
        recognition.$initializationFailed.sink { [weak self] in self?.recognitionFailed = $0 }
            .store(in: &subscriptions)
        // Ignore brief tracking gaps so the capture message does not flicker.
        recognition.$hasHands
            .removeDuplicates()
            .map { visible -> AnyPublisher<Bool, Never> in
                visible
                    ? Just(true).eraseToAnyPublisher()
                    : Just(false).delay(for: .seconds(1), scheduler: DispatchQueue.main).eraseToAnyPublisher()
            }
            .switchToLatest()
            .removeDuplicates()
            .sink { [weak self] in self?.handsInView = $0 }
            .store(in: &subscriptions)
    }

    var canConfirm: Bool {
        !isApplyingPrediction && !recognizedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Camera Lifecycle

    func activateCamera() {
        switch cameraStatus {
        case .requestingPermission, .starting, .running:
            return
        default:
            break
        }

        cameraTask?.cancel()
        cameraStatus = .starting
        cameraTask = Task { [weak self] in
            guard let self else { return }
            switch AVCaptureDevice.authorizationStatus(for: .video) {
            case .authorized:
                break
            case .notDetermined:
                cameraStatus = .requestingPermission
                let granted = await AVCaptureDevice.requestAccess(for: .video)
                guard !Task.isCancelled else { return }
                guard granted else {
                    cameraStatus = .denied
                    return
                }
            case .denied:
                cameraStatus = .denied
                return
            case .restricted:
                cameraStatus = .restricted
                return
            @unknown default:
                cameraStatus = .failed("تعذّر التحقق من إذن الكاميرا.")
                return
            }

            guard !Task.isCancelled else { return }
            cameraStatus = .starting
            do {
                let front = try await cameraService.start()
                guard !Task.isCancelled else { return }
                isFrontCamera = front
                cameraStatus = .running
                recognition.setActive(true)
            } catch {
                guard !Task.isCancelled else { return }
                cameraStatus = .failed(error.localizedDescription)
            }
        }
    }

    func deactivateCamera() {
        cameraTask?.cancel()
        cameraTask = nil
        recognition.setActive(false)
        cameraService.stop()
        cameraStatus = .idle
        handsInView = false
    }

    func zoomCamera(by scale: CGFloat) {
        guard cameraStatus == .running, !isSwitchingCamera else { return }
        cameraService.zoom(by: scale, front: isFrontCamera)
    }

    #if DEBUG
    // Manual input exercises the same actions as recognized signs.
    func editTestRequest(_ text: String) {
        dismissUndo()
        invalidateModelDraft()
        recognizedText = text
    }
    #endif

    func flipCamera() async {
        guard cameraStatus == .running, !isSwitchingCamera else { return }
        isSwitchingCamera = true
        cameraActionError = nil
        recognition.setActive(false)
        defer {
            isSwitchingCamera = false
            if cameraStatus == .running { recognition.setActive(true) }
        }
        do {
            let front = try await cameraService.flip()
            guard cameraStatus == .running else { return }
            isFrontCamera = front
        } catch {
            cameraActionError = error.localizedDescription
        }
    }

    func applySigns(_ signs: [String]) {
        guard cameraStatus == .running, !isSwitchingCamera, recognitionIsReady,
              !isApplyingPrediction, !signs.isEmpty else { return }
        dismissUndo()
        if selectedSigns.isEmpty { textBeforeSigns = recognizedText }
        selectedSigns.append(contentsOf: signs)
        translationRevision += 1
        let revision = translationRevision
        isApplyingPrediction = true
        predictedSigns = []
        suggestedSigns = []
        recognition.clearSuggestions()

        // Re-translate the entire selected sequence so multi-sign Arabic rules still apply.
        recognition.translateSelection(selectedSigns) { [weak self] text in
            guard let self, self.translationRevision == revision else { return }
            self.isApplyingPrediction = false
            let prefix = self.textBeforeSigns.trimmingCharacters(in: .whitespacesAndNewlines)
            self.recognizedText = [prefix, text].filter { !$0.isEmpty }.joined(separator: " ")
        }
    }

    // Hides wrong suggestions and keeps the text already chosen.
    func dismissSuggestions() {
        predictedSigns = []
        suggestedSigns = []
        recognition.clearSuggestions()
    }

    private func invalidateModelDraft() {
        translationRevision += 1
        selectedSigns.removeAll()
        textBeforeSigns = ""
        isApplyingPrediction = false
        predictedSigns = []
        suggestedSigns = []
        recognition.clearSuggestions()
    }

    // Swift Character preserves extended grapheme clusters, including Arabic marks.
    func deleteLastCharacter() {
        guard !recognizedText.isEmpty else { return }
        invalidateModelDraft()
        recognizedText.removeLast()
    }

    func resetRequest(automaticallyDismissUndo: Bool = true) {
        guard canConfirm else { return }
        dismissUndo()
        invalidateModelDraft()
        textBeforeReset = recognizedText
        recognizedText = ""
        canUndoReset = true

        // VoiceOver users can keep the action available without a time limit.
        guard automaticallyDismissUndo else { return }
        undoExpiryTask = Task { [weak self] in
            do {
                try await Task.sleep(nanoseconds: 8_000_000_000)
            } catch {
                return
            }
            self?.dismissUndo()
        }
    }

    func undoReset() {
        guard let previousText = textBeforeReset else { return }
        recognizedText = previousText
        dismissUndo()
    }

    // Starting a new conversation is deliberate, unlike accidental reset.
    func beginNewRequest() {
        dismissUndo()
        invalidateModelDraft()
        recognizedText = ""
    }

    private func dismissUndo() {
        undoExpiryTask?.cancel()
        undoExpiryTask = nil
        textBeforeReset = nil
        canUndoReset = false
    }
}
