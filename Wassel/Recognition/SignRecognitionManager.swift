//
//  SignRecognitionManager.swift
//  WaslMLTest
//
//  Created by wateen Alrumayh on 23/12/2026.
//


import Foundation
import CoreML

// The live pipeline finishes initialization before handing the model to its inference queue.
nonisolated final class SignRecognitionManager: @unchecked Sendable {

    private let model: MLModel
    private let vocabulary: GlossVocabulary

    init() throws {

        let configuration = MLModelConfiguration()
        configuration.computeUnits = .cpuOnly

        guard let modelURL = Bundle.main.url(
            forResource: "WaslRound1_Flexible",
            withExtension: "mlmodelc"
        ) else {
            throw RecognitionError.modelNotFound
        }

        model = try MLModel(
            contentsOf: modelURL,
            configuration: configuration
        )

        vocabulary = try GlossVocabulary()
    }

    // MARK: - Prediction

    func predict(pose: MLMultiArray) throws -> MLMultiArray {

        let input = try MLDictionaryFeatureProvider(
            dictionary: [
                "pose": MLFeatureValue(multiArray: pose)
            ]
        )

        let prediction = try model.prediction(from: input)

        guard let logits = prediction
            .featureValue(for: "logits")?
            .multiArrayValue else {

            throw RecognitionError.invalidOutput
        }

        return logits
    }

    // MARK: - Recognize Signs

    func recognize(pose: MLMultiArray) throws -> [String] {

        let logits = try predict(pose: pose)

        let ids = try CTCDecoder.decode(
            logits: logits
        )

        return try vocabulary.words(for: ids)
    }

    // MARK: - Test Sample

    func testModel() throws -> String {

        guard let url = Bundle.main.url(
            forResource: "test_pose",
            withExtension: "json"
        ) else {
            throw RecognitionError.testFileNotFound
        }

        let data = try Data(contentsOf: url)

        let sample = try JSONDecoder().decode(
            TestPose.self,
            from: data
        )

        guard sample.shape == [1, 168, 86, 7],
              sample.values.count == 101136 else {
            throw RecognitionError.invalidInput
        }

        let pose = try MLMultiArray(
            shape: sample.shape.map { NSNumber(value: $0) },
            dataType: .float32
        )

        for index in sample.values.indices {

            pose[index] = NSNumber(
                value: sample.values[index]
            )
        }

        // MARK: - Run Model

        let start = Date()

        let logits = try predict(pose: pose)

        let elapsed = Date().timeIntervalSince(start)

        let outputShape = logits.shape.map {
            $0.intValue
        }

        guard outputShape == [42, 1, 684] else {
            throw RecognitionError.invalidOutput
        }

        for index in 0..<logits.count {

            guard logits[index].floatValue.isFinite else {
                throw RecognitionError.invalidOutput
            }
        }

        // MARK: - CTC Decoding

        let decodeStart = Date()

        let decodedIDs = try CTCDecoder.decode(
            logits: logits
        )

        let decodeTime = Date().timeIntervalSince(decodeStart)

        // MARK: - Convert IDs to Words

        let words = try vocabulary.words(
            for: decodedIDs
        )

        let expectedWords = [
            "هو", "شخص", "هو", "طيب"
        ]

        let idsMatch = decodedIDs == sample.expected_ids
        let wordsMatch = words == expectedWords

        let sentence = words.joined(separator: " ")

        // MARK: - Test Result

        let result = """
        Model prediction successful!

        Inference time:
        \(String(format: "%.3f", elapsed)) seconds

        Decoding time:
        \(String(format: "%.3f", decodeTime)) seconds

        Expected IDs:
        \(sample.expected_ids)

        Decoded IDs:
        \(decodedIDs)

        IDs Match: \(idsMatch ? "PASS" : "FAIL")

        Expected words:
        \(expectedWords.joined(separator: " "))

        Recognized words:
        \(sentence)

        Words Match: \(wordsMatch ? "PASS" : "FAIL")
        """

        print(result)

        return result
    }
}

// MARK: - Test Data

nonisolated private struct TestPose: Decodable {

    let shape: [Int]
    let values: [Float]
    let expected_ids: [Int]
}

// MARK: - Errors

nonisolated enum RecognitionError: LocalizedError {

    case modelNotFound
    case testFileNotFound
    case invalidInput
    case invalidOutput

    var errorDescription: String? {

        switch self {

        case .modelNotFound:
            return "Core ML model not found."

        case .testFileNotFound:
            return "test_pose.json not found."

        case .invalidInput:
            return "Invalid input data."

        case .invalidOutput:
            return "Invalid model output."
        }
    }
}
