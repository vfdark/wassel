import Foundation
@preconcurrency import AVFoundation

// Session configuration, input switching, start and stop are confined to one queue.
// The preview layer is the only UI consumer of the session reference.
// Explicit nonisolation also supports projects using MainActor default isolation.
nonisolated final class CameraService: @unchecked Sendable {
    let session = AVCaptureSession()

    private let sessionQueue = DispatchQueue(label: "wassel.camera.session")
    private let frameDelegate: FrameDelegate
    private let frameQueue = DispatchQueue(label: "wassel.camera.frames", qos: .userInitiated)
    private let videoOutput = AVCaptureVideoDataOutput()
    private var captureRotation: AVCaptureDevice.RotationCoordinator?
    private var rotationObservation: NSKeyValueObservation?
    private var currentInput: AVCaptureDeviceInput?

    init(onFrame: @escaping @Sendable (CMSampleBuffer) -> Void) {
        frameDelegate = FrameDelegate(onFrame: onFrame)
        observeSessionEvents()
    }

    // Log interruptions and runtime errors, and restart the session when iOS stops it,
    // so the preview doesn't stay blank while the UI still thinks the camera is running.
    private func observeSessionEvents() {
        let center = NotificationCenter.default
        center.addObserver(forName: AVCaptureSession.wasInterruptedNotification,
                           object: session, queue: nil) { note in
            // 1 = app in background, 2 = audio device in use, 3 = video in use by another app,
            // 4 = multitasking, 5 = system pressure, 6 = sensitive content mitigation.
            let reason = note.userInfo?[AVCaptureSessionInterruptionReasonKey] as? Int
            print("[Camera] interrupted, reason code: \(reason.map(String.init) ?? "unknown")")
        }
        center.addObserver(forName: AVCaptureSession.interruptionEndedNotification,
                           object: session, queue: nil) { _ in
            print("[Camera] interruption ended")
        }
        center.addObserver(forName: AVCaptureSession.runtimeErrorNotification,
                           object: session, queue: nil) { [weak self] note in
            let error = note.userInfo?[AVCaptureSessionErrorKey] as? AVError
            print("[Camera] runtime error: \(String(describing: error))")
            // Media services resets can be recovered by starting the session again.
            self?.sessionQueue.async { [weak self] in
                guard let self, !self.session.isRunning, self.currentInput != nil else { return }
                self.session.startRunning()
                print("[Camera] restarted after error, running: \(self.session.isRunning)")
            }
        }
    }

    private final class FrameDelegate: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
        let onFrame: @Sendable (CMSampleBuffer) -> Void

        init(onFrame: @escaping @Sendable (CMSampleBuffer) -> Void) {
            self.onFrame = onFrame
        }

        func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
                           from connection: AVCaptureConnection) {
            onFrame(sampleBuffer)
        }
    }

    enum CameraError: LocalizedError {
        case unavailable
        case cannotAddInput
        case cannotAddOutput
        case failedToStart

        var errorDescription: String? {
            switch self {
            case .unavailable:
                return "الكاميرا غير متاحة. يُرجى تجربة التطبيق على iPhone حقيقي."
            case .cannotAddInput:
                return "تعذّر إعداد الكاميرا."
            case .cannotAddOutput:
                return "تعذّر إعداد إطارات الكاميرا للتعرّف على الإشارة."
            case .failedToStart:
                return "تعذّر تشغيل الكاميرا. يُرجى المحاولة مرة أخرى."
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
                    print("[Camera] running, front: \(currentInput?.device.position == .front)")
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
                        configureRecognitionConnection()
                        session.commitConfiguration()
                        continuation.resume(returning: target == .front)
                    } else {
                        // Restore the original input if switching is unsupported.
                        if session.canAddInput(previousInput) {
                            session.addInput(previousInput)
                            currentInput = previousInput
                            configureRecognitionConnection()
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
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoOutput.setSampleBufferDelegate(frameDelegate, queue: frameQueue)
        if !session.outputs.contains(videoOutput) {
            guard session.canAddOutput(videoOutput) else {
                session.removeInput(input)
                throw CameraError.cannotAddOutput
            }
            session.addOutput(videoOutput)
        }
        currentInput = input
        configureRecognitionConnection()
    }

    private func configureRecognitionConnection() {
        guard let device = currentInput?.device,
              let connection = videoOutput.connection(with: .video) else { return }
        let coordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: nil)
        captureRotation = coordinator
        rotationObservation = coordinator.observe(\.videoRotationAngleForHorizonLevelCapture) {
            [weak self] _, _ in
            guard let self else { return }
            self.sessionQueue.async { [weak self] in self?.updateRecognitionRotation() }
        }
        updateRecognitionRotation()

        // Keep the model input unmirrored so left/right landmarks stay consistent.
        if connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = false
        }
    }

    private func updateRecognitionRotation() {
        guard let rotation = captureRotation,
              let connection = videoOutput.connection(with: .video) else { return }
        // Avoid changing the pixel-buffer orientation for small hand movements.
        let quarterTurns = (rotation.videoRotationAngleForHorizonLevelCapture / 90).rounded()
        let angle = (quarterTurns * 90).truncatingRemainder(dividingBy: 360)
        if connection.isVideoRotationAngleSupported(angle), connection.videoRotationAngle != angle {
            connection.videoRotationAngle = angle
        }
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
