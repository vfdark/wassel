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

    let cameraService = CameraService()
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
    }

    var canConfirm: Bool {
        !recognizedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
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
            } catch {
                guard !Task.isCancelled else { return }
                cameraStatus = .failed(error.localizedDescription)
            }
        }
    }

    func deactivateCamera() {
        cameraTask?.cancel()
        cameraTask = nil
        cameraService.stop()
        cameraStatus = .idle
    }

    func zoomCamera(by scale: CGFloat) {
        guard cameraStatus == .running, !isSwitchingCamera else { return }
        cameraService.zoom(by: scale, front: isFrontCamera)
    }

    #if DEBUG
    // Manual input exercises the same actions as recognized signs.
    func editTestRequest(_ text: String) {
        dismissUndo()
        recognizedText = text
    }
    #endif

    func flipCamera() async {
        guard cameraStatus == .running, !isSwitchingCamera else { return }
        isSwitchingCamera = true
        cameraActionError = nil
        defer { isSwitchingCamera = false }
        do {
            let front = try await cameraService.flip()
            guard cameraStatus == .running else { return }
            isFrontCamera = front
        } catch {
            cameraActionError = error.localizedDescription
        }
    }

    // Call once for each completed result, not for every camera frame.
    func appendRecognizedSegment(_ segment: String) {
        let cleaned = segment.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        // A new result invalidates the previous reset snapshot.
        // This prevents Undo from overwriting newly recognized text.
        dismissUndo()
        recognizedText += recognizedText.isEmpty ? cleaned : " " + cleaned
    }

    // Swift Character preserves extended grapheme clusters, including Arabic marks.
    func deleteLastCharacter() {
        guard !recognizedText.isEmpty else { return }
        recognizedText.removeLast()
    }

    func resetRequest(automaticallyDismissUndo: Bool = true) {
        guard canConfirm else { return }
        dismissUndo()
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
        recognizedText = ""
    }

    private func dismissUndo() {
        undoExpiryTask?.cancel()
        undoExpiryTask = nil
        textBeforeReset = nil
        canUndoReset = false
    }
}
