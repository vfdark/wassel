//
//  PoseExtractor.swift
//  WaslMLTest
//
//  Created by wateen Alrumayh on 23/12/2026.
//
//
//  PoseExtractor.swift
//  WaslMLTest
//
import Foundation
import UIKit
import CoreMedia
import CoreImage
import MediaPipeTasksVision

nonisolated final class PoseExtractor {

    private let holisticLandmarker: HolisticLandmarker

    private let ciContext = CIContext()

    private let targetWidth: Float = 2160
    private let targetHeight: Float = 3840

    private var lastTimestamp = -1

    // MARK: - Initialization

    init() throws {

        guard let modelPath = Bundle.main.path(
            forResource: "holistic_landmarker",
            ofType: "task"
        ) else {

            throw PoseExtractorError.modelNotFound(
                "holistic_landmarker"
            )
        }

        var options = HolisticLandmarkerOptions()

        options.baseOptions.modelAssetPath = modelPath

        options.runningMode = .video

        options.minFaceDetectionConfidence = 0.5
        options.minFacePresenceConfidence = 0.5

        options.minPoseDetectionConfidence = 0.5
        options.minPosePresenceConfidence = 0.5

        options.minHandLandmarksConfidence = 0.5

        options.outputFaceBlendshapes = false
        options.outputPoseSegmentationMasks = false

        holisticLandmarker = try HolisticLandmarker(
            options: options
        )

        print("Holistic PoseExtractor initialized successfully")
    }

    // MARK: - Camera Frame

    func extract(
        sampleBuffer: CMSampleBuffer,
        orientation: UIImage.Orientation,
        timestamp: Int
    ) throws -> PoseFrame {

        guard let pixelBuffer =
            CMSampleBufferGetImageBuffer(sampleBuffer)
        else {
            throw PoseExtractorError.invalidLandmarks
        }

        let source = CIImage(
            cvPixelBuffer: pixelBuffer
        )

        // Same portrait_crop calculation as Python.

        let width = source.extent.width
        let height = source.extent.height

        let cropWidth = min(
            width,
            max(
                1,
                (height * 2160 / 3840)
                    .rounded(.toNearestOrEven)
            )
        )

        let cropHeight = min(
            height,
            max(
                1,
                (width * 3840 / 2160)
                    .rounded(.toNearestOrEven)
            )
        )

        let x = floor(
            (width - cropWidth) / 2
        )

        let y = floor(
            (height - cropHeight) / 2
        )

        // Core Image uses a bottom-left origin.
        // Python uses a top-left origin.

        let rect = CGRect(
            x: source.extent.minX + x,
            y: source.extent.maxY - y - cropHeight,
            width: cropWidth,
            height: cropHeight
        )

        guard let cropped = ciContext.createCGImage(
            source,
            from: rect
        ) else {

            throw PoseExtractorError.invalidLandmarks
        }

        let image = try MPImage(
            uiImage: UIImage(cgImage: cropped)
        )

        return try extract(
            image: image,
            timestamp: timestamp
        )
    }

    // MARK: - Extract Landmarks

    func extract(
        image: MPImage,
        timestamp: Int
    ) throws -> PoseFrame {

        let safeTimestamp = max(
            timestamp,
            lastTimestamp + 1
        )

        lastTimestamp = safeTimestamp

        let result = try holisticLandmarker.detect(
            videoFrame: image,
            timestampInMilliseconds: safeTimestamp
        )

        // 553 landmarks, each containing x and y.

        var points = Array(
            repeating: [Float(0), Float(0)],
            count: 553
        )

        // MARK: - Right Hand (0...20)

        let rightHand = result.rightHandLandmarks

        let hasRightHand = rightHand.count == 21

        if hasRightHand {

            for (index, landmark) in rightHand.enumerated() {

                points[index] = [

                    landmark.x * targetWidth,

                    landmark.y * targetHeight
                ]
            }
        }

        // MARK: - Left Hand (21...41)

        let leftHand = result.leftHandLandmarks

        let hasLeftHand = leftHand.count == 21

        if hasLeftHand {

            for (index, landmark) in leftHand.enumerated() {

                points[21 + index] = [

                    landmark.x * targetWidth,

                    landmark.y * targetHeight
                ]
            }
        }

        // MARK: - Face (42...519)

        let face = result.faceLandmarks

        let hasFace = face.count == 478

        if hasFace {

            for (index, landmark) in face.enumerated() {

                points[42 + index] = [

                    landmark.x * targetWidth,

                    landmark.y * targetHeight
                ]
            }
        }

        // MARK: - Body (520...552)

        let body = result.poseLandmarks

        let hasBody = body.count == 33

        if hasBody {

            for (index, landmark) in body.enumerated() {

                points[520 + index] = [

                    landmark.x * targetWidth,

                    landmark.y * targetHeight
                ]
            }
        }

        // MARK: - Validation

        guard points.count == 553,

              points.allSatisfy({

                  $0.count == 2 &&

                  $0.allSatisfy { $0.isFinite }

              })

        else {

            throw PoseExtractorError.invalidLandmarks
        }

        return PoseFrame(

            timestamp: safeTimestamp,

            points: points,

            hasRightHand: hasRightHand,

            hasLeftHand: hasLeftHand,

            hasFace: hasFace,

            hasBody: hasBody
        )
    }
}

// MARK: - Pose Frame

nonisolated struct PoseFrame {

    let timestamp: Int

    let points: [[Float]]

    let hasRightHand: Bool

    let hasLeftHand: Bool

    let hasFace: Bool

    let hasBody: Bool

    var hasHands: Bool {

        hasRightHand || hasLeftHand
    }

    var isValidForRecognition: Bool {

        hasHands && hasBody
    }
}

// MARK: - Errors

nonisolated enum PoseExtractorError: LocalizedError {

    case modelNotFound(String)

    case invalidLandmarks

    var errorDescription: String? {

        switch self {

        case .modelNotFound(let name):

            return "Model not found: \(name).task"

        case .invalidLandmarks:

            return "Invalid pose landmarks."
        }
    }
}
