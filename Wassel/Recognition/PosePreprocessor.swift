//
//  PosePreprocessor.swift
//  WaslMLTest
//
//  Created by wateen Alrumayh on 23/12/2026.
//


import Foundation
import CoreML

nonisolated struct PosePreprocessor {

    static let rawPointCount = 553
    static let modelPointCount = 86
    static let featureCount = 7

    private static let lips = [
        0, 17, 37, 39, 40,
        61, 84, 91, 146, 181,
        185, 267, 269, 270, 291,
        314, 321, 375, 405
    ]

    // Body + Right Hand + Left Hand + Lips

    private static let selectedPoints =
        Array(520..<545) +
        Array(0..<42) +
        lips.map { $0 + 42 }

    static func prepare(
        raw: [[[Float]]]
    ) throws -> MLMultiArray {

        // MARK: - Validate Input

        guard !raw.isEmpty else {
            throw PreprocessingError.emptyInput
        }

        for frame in raw {

            guard frame.count == rawPointCount else {
                throw PreprocessingError.invalidShape
            }

            for point in frame {

                guard point.count == 2 else {
                    throw PreprocessingError.invalidShape
                }

                guard point.allSatisfy({ $0.isFinite }) else {
                    throw PreprocessingError.invalidValues
                }
            }
        }

        let frameCount = raw.count

        // MARK: - Select 86 Points

        let pose = raw.map { frame in

            selectedPoints.map { index in
                frame[index]
            }
        }

        // MARK: - Position and Motion Features

        var data = Array(
            repeating: Array(
                repeating: Array(
                    repeating: Float(0),
                    count: featureCount
                ),
                count: modelPointCount
            ),
            count: frameCount
        )

        for t in 0..<frameCount {

            for p in 0..<modelPointCount {

                let x = pose[t][p][0]
                let y = pose[t][p][1]

                data[t][p][0] = x
                data[t][p][1] = y

                // Previous-frame motion

                if t > 0 {

                    data[t][p][2] =
                        x - pose[t - 1][p][0]

                    data[t][p][3] =
                        y - pose[t - 1][p][1]
                }

                // Next-frame motion

                if t < frameCount - 1 {

                    data[t][p][4] =
                        x - pose[t + 1][p][0]

                    data[t][p][5] =
                        y - pose[t + 1][p][1]
                }

                data[t][p][6] = 0
            }
        }

        // MARK: - Padding and Downsampling

        let paddedCount = ((frameCount + 3) / 4) * 4

        var processed: [[[Float]]] = []

        for index in stride(
            from: 0,
            to: paddedCount,
            by: 2
        ) {

            let sourceIndex = min(
                index,
                frameCount - 1
            )

            processed.append(data[sourceIndex])
        }

        // MARK: - Normalize Features

        for t in processed.indices {

            for p in 0..<modelPointCount {

                for f in 0..<6 {

                    processed[t][p][f] =
                        processed[t][p][f] / 5119.5 - 1
                }
            }
        }

        // MARK: - Normalize Body

        let bodyCenterX =
            (processed[0][0][0] +
             processed[0][1][0]) / 2

        let bodyCenterY =
            (processed[0][0][1] +
             processed[0][1][1]) / 2

        for t in processed.indices {

            for p in 0..<25 {

                processed[t][p][0] -= bodyCenterX
                processed[t][p][1] -= bodyCenterY
            }
        }

        // MARK: - Normalize Hands and Lips

        let groups: [Range<Int>] = [
            25..<46,
            46..<67,
            67..<86
        ]

        for t in processed.indices {

            for group in groups {

                let originX =
                    processed[t][group.lowerBound][0]

                let originY =
                    processed[t][group.lowerBound][1]

                for p in group {

                    processed[t][p][0] -= originX
                    processed[t][p][1] -= originY
                }
            }
        }

        // MARK: - Temporal Padding

        let leftPadding = 6

        let rightPadding =
            (4 - processed.count % 4) % 4 + 6

        let firstFrame = processed[0]

        let lastFrame =
            processed[processed.count - 1]

        let finalFrames =
            Array(
                repeating: firstFrame,
                count: leftPadding
            ) +
            processed +
            Array(
                repeating: lastFrame,
                count: rightPadding
            )

        let finalCount = finalFrames.count

        guard (16...200).contains(finalCount) else {
            throw PreprocessingError.unsupportedLength(
                finalCount
            )
        }

        // MARK: - Create Core ML Input

        let output = try MLMultiArray(
            shape: [
                NSNumber(value: 1),
                NSNumber(value: finalCount),
                NSNumber(value: modelPointCount),
                NSNumber(value: featureCount)
            ],
            dataType: .float32
        )

        for t in 0..<finalCount {

            for p in 0..<modelPointCount {

                for f in 0..<featureCount {

                    let index =
                        t * modelPointCount * featureCount +
                        p * featureCount +
                        f

                    output[index] = NSNumber(
                        value: finalFrames[t][p][f]
                    )
                }
            }
        }

        return output
    }
}

// MARK: - Errors

nonisolated enum PreprocessingError: LocalizedError {

    case emptyInput
    case invalidShape
    case invalidValues
    case unsupportedLength(Int)

    var errorDescription: String? {

        switch self {

        case .emptyInput:
            return "No pose frames provided."

        case .invalidShape:
            return "Invalid raw pose shape."

        case .invalidValues:
            return "Invalid pose values."

        case .unsupportedLength(let length):
            return "Unsupported sequence length: \(length)"
        }
    }
}
