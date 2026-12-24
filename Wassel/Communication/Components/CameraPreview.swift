import SwiftUI
import AVFoundation
import UIKit

// UIViewRepresentable bridges the AVFoundation preview layer into SwiftUI.
// This component displays video only; it does not own session configuration.
struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    let isFrontCamera: Bool
    let onZoom: (CGFloat) -> Void

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.backgroundColor = .black
        view.previewLayer.videoGravity = .resizeAspectFill
        view.onZoom = onZoom
        view.addGestureRecognizer(UIPinchGestureRecognizer(
            target: view, action: #selector(PreviewView.pinch(_:))
        ))
        view.previewLayer.session = session
        view.isFrontCamera = isFrontCamera
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.onZoom = onZoom
        uiView.isFrontCamera = isFrontCamera
        uiView.updateConnection()
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass {
            AVCaptureVideoPreviewLayer.self
        }

        var previewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }

        var isFrontCamera = true
        var onZoom: ((CGFloat) -> Void)?
        private var rotation: AVCaptureDevice.RotationCoordinator?
        private var observation: NSKeyValueObservation?

        @objc func pinch(_ gesture: UIPinchGestureRecognizer) {
            guard gesture.state == .changed else { return }
            // Send incremental changes so reversing at a zoom limit feels immediate.
            onZoom?(gesture.scale)
            gesture.scale = 1
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            updateConnection()
        }

        func updateConnection() {
            guard let connection = previewLayer.connection,
                  let input = connection.inputPorts.first?.input as? AVCaptureDeviceInput,
                  (input.device.position == .front) == isFrontCamera else { return }

            // Each sensor has its own mounting angle. Rebind after a camera switch.
            if rotation?.device !== input.device {
                let coordinator = AVCaptureDevice.RotationCoordinator(
                    device: input.device, previewLayer: previewLayer
                )
                rotation = coordinator
                observation = coordinator.observe(\.videoRotationAngleForHorizonLevelPreview) {
                    [weak self] _, _ in
                    Task { @MainActor [weak self] in self?.updateConnection() }
                }
            }
            if let angle = rotation?.videoRotationAngleForHorizonLevelPreview,
               connection.isVideoRotationAngleSupported(angle),
               connection.videoRotationAngle != angle {
                connection.videoRotationAngle = angle
            }

            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = isFrontCamera
            }
            // Mirror the front preview only. Future AI frames need a separate,
            // documented orientation and mirroring contract with the model.
        }
    }
}
