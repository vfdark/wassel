import Foundation
@preconcurrency import AVFoundation

// Session configuration, input switching, start and stop are confined to one queue.
// The preview layer is the only UI consumer of the session reference.
// Explicit nonisolation also supports projects using MainActor default isolation.
nonisolated final class CameraService: @unchecked Sendable {
    let session = AVCaptureSession()

    private let sessionQueue = DispatchQueue(label: "wassel.camera.session")
    private var currentInput: AVCaptureDeviceInput?

    enum CameraError: LocalizedError {
        case unavailable
        case cannotAddInput
        case failedToStart

        var errorDescription: String? {
            switch self {
            case .unavailable:
                return "الكاميرا غير متاحة. جرّبي التطبيق على iPhone حقيقي."
            case .cannotAddInput:
                return "تعذّر إعداد الكاميرا."
            case .failedToStart:
                return "تعذّر تشغيل الكاميرا. حاولي مرة أخرى."
            }
        }
    }

    // Returns true when the front camera is active.
    func start() async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            sessionQueue.async { [self] in
                do {
                    if currentInput == nil {
                        try configureInitialInput()
                    }
                    if !session.isRunning {
                        // Blocking AVFoundation work must not run on the main thread.
                        session.startRunning()
                    }
                    guard session.isRunning else {
                        throw CameraError.failedToStart
                    }
                    continuation.resume(returning:
                        currentInput?.device.position == .front
                    )
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    func stop() {
        sessionQueue.async { [self] in
            if session.isRunning {
                session.stopRunning()
            }
        }
    }

    func zoom(by scale: CGFloat, front: Bool) {
        sessionQueue.async { [self] in
            // Ignore delayed pinch events from the previous camera.
            guard session.isRunning, let device = currentInput?.device,
                  (device.position == .front) == front,
                  scale.isFinite, scale > 0 else { return }
            do {
                try device.lockForConfiguration()
                defer { device.unlockForConfiguration() }
                device.videoZoomFactor = min(device.maxAvailableVideoZoomFactor,
                    max(device.minAvailableVideoZoomFactor, device.videoZoomFactor * scale))
            } catch {
                // A temporary lock failure leaves the current zoom unchanged.
                return
            }
        }
    }

    func flip() async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            sessionQueue.async { [self] in
                do {
                    guard let previousInput = currentInput else {
                        throw CameraError.unavailable
                    }
                    let target: AVCaptureDevice.Position =
                        previousInput.device.position == .front ? .back : .front
                    let replacement = try makeInput(position: target)

                    session.beginConfiguration()
                    session.removeInput(previousInput)

                    if session.canAddInput(replacement) {
                        session.addInput(replacement)
                        currentInput = replacement
                        session.commitConfiguration()
                        continuation.resume(returning: target == .front)
                    } else {
                        // Restore the original input if switching is unsupported.
                        if session.canAddInput(previousInput) {
                            session.addInput(previousInput)
                            currentInput = previousInput
                        } else {
                            currentInput = nil
                        }
                        session.commitConfiguration()
                        throw CameraError.cannotAddInput
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func configureInitialInput() throws {
        // Front camera is the default; use the rear camera only if necessary.
        let input: AVCaptureDeviceInput
        if let front = try? makeInput(position: .front) {
            input = front
        } else {
            input = try makeInput(position: .back)
        }

        session.beginConfiguration()
        defer { session.commitConfiguration() }
        if session.canSetSessionPreset(.hd1280x720) {
            session.sessionPreset = .hd1280x720
        }
        guard session.canAddInput(input) else {
            throw CameraError.cannotAddInput
        }
        session.addInput(input)
        currentInput = input
        // No audio input or recording output is added in this step.
    }

    private func makeInput(position: AVCaptureDevice.Position) throws -> AVCaptureDeviceInput {
        guard let device = AVCaptureDevice.default(
            .builtInWideAngleCamera,
            for: .video,
            position: position
        ) else {
            throw CameraError.unavailable
        }
        return try AVCaptureDeviceInput(device: device)
    }
}
