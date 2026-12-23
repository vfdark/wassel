//
//  CameraManager.swift
//  WaslMLTest
//
//  Created by wateen Alrumayh on 23/12/2026.
//

import Foundation
import AVFoundation
import UIKit
import Combine
import SwiftUI

final class CameraManager:
    NSObject,
    ObservableObject,
    AVCaptureVideoDataOutputSampleBufferDelegate {

    @Published private(set) var errorMessage = ""

    let session = AVCaptureSession()

    private let sessionQueue = DispatchQueue(
        label: "wasl.camera.session"
    )

    private let frameQueue = DispatchQueue(
        label: "wasl.camera.frames"
    )

    private let recognitionManager: LiveRecognitionManager

    private var isConfigured = false

    init(
        recognitionManager: LiveRecognitionManager
    ) {
        self.recognitionManager = recognitionManager
        super.init()
    }

    // MARK: - Permission

    func start() {

        switch AVCaptureDevice.authorizationStatus(
            for: .video
        ) {

        case .authorized:
            configureAndStart()

        case .notDetermined:

            AVCaptureDevice.requestAccess(
                for: .video
            ) { [weak self] granted in

                if granted {
                    self?.configureAndStart()
                } else {
                    self?.publishError(
                        "Camera permission denied."
                    )
                }
            }

        default:

            publishError(
                "Camera permission denied."
            )
        }
    }

    // MARK: - Configure Camera

    private func configureAndStart() {

        sessionQueue.async {

            if !self.isConfigured {

                do {

                    try self.configure()

                    self.isConfigured = true

                } catch {

                    self.publishError(
                        error.localizedDescription
                    )

                    return
                }
            }

            if !self.session.isRunning {

                self.session.startRunning()
            }
        }
    }

    private func configure() throws {

        session.beginConfiguration()

        defer {
            session.commitConfiguration()
        }

        session.sessionPreset = .hd1280x720

        guard let camera = AVCaptureDevice.default(
            .builtInWideAngleCamera,
            for: .video,
            position: .front
        ) else {
            throw CameraError.cameraNotFound
        }

        let input = try AVCaptureDeviceInput(
            device: camera
        )

        guard session.canAddInput(input) else {
            throw CameraError.cannotAddInput
        }

        session.addInput(input)

        let output = AVCaptureVideoDataOutput()

        output.alwaysDiscardsLateVideoFrames = true

        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String:
                kCVPixelFormatType_32BGRA
        ]

        output.setSampleBufferDelegate(
            self,
            queue: frameQueue
        )

        guard session.canAddOutput(output) else {
            throw CameraError.cannotAddOutput
        }

        session.addOutput(output)

        if let connection = output.connection(
            with: .video
        ) {

            // Landscape frame, like Python.

            if connection.isVideoRotationAngleSupported(0) {

                connection.videoRotationAngle = 0
            }

            // Do not mirror the model input.

            if connection.isVideoMirroringSupported {

                connection.automaticallyAdjustsVideoMirroring =
                    false

                connection.isVideoMirrored = false
            }
        }
    }

    // MARK: - Stop Camera

    func stop() {

        sessionQueue.async {

            if self.session.isRunning {

                self.session.stopRunning()
            }
        }
    }

    // MARK: - Camera Frames

    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {

        recognitionManager.processFrame(
            sampleBuffer,
            orientation: .up
        )
    }

    private func publishError(
        _ message: String
    ) {

        DispatchQueue.main.async {

            self.errorMessage = message
        }
    }
}

// MARK: - Camera Preview

struct CameraPreview: UIViewRepresentable {

    let session: AVCaptureSession

    func makeUIView(
        context: Context
    ) -> CameraPreviewView {

        let view = CameraPreviewView()

        view.previewLayer.session = session

        view.previewLayer.videoGravity =
            .resizeAspectFill

        return view
    }

    func updateUIView(
        _ uiView: CameraPreviewView,
        context: Context
    ) {

        uiView.previewLayer.session = session

        if let connection =
            uiView.previewLayer.connection {

            if connection.isVideoRotationAngleSupported(0) {

                connection.videoRotationAngle = 0
            }

            // Mirror the preview only.

            if connection.isVideoMirroringSupported {

                connection.automaticallyAdjustsVideoMirroring =
                    false

                connection.isVideoMirrored = true
            }
        }
    }
}

final class CameraPreviewView: UIView {

    override class var layerClass: AnyClass {

        AVCaptureVideoPreviewLayer.self
    }

    var previewLayer: AVCaptureVideoPreviewLayer {

        layer as! AVCaptureVideoPreviewLayer
    }
}

// MARK: - Camera Errors

enum CameraError: LocalizedError {

    case cameraNotFound
    case cannotAddInput
    case cannotAddOutput

    var errorDescription: String? {

        switch self {

        case .cameraNotFound:
            return "Front camera not found."

        case .cannotAddInput:
            return "Cannot add camera input."

        case .cannotAddOutput:
            return "Cannot add camera output."
        }
    }
}
