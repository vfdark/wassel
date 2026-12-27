//
//  GlossVocabulary.swift
//  WaslMLTest
//
//  Created by wateen Alrumayh on 23/12/2026.
//


import Foundation

nonisolated struct GlossVocabulary {

    private let vocabulary: [String: String]

    init() throws {

        guard let url = Bundle.main.url(
            forResource: "gloss_vocabulary",
            withExtension: "json"
        ) else {
            throw VocabularyError.fileNotFound
        }

        let data = try Data(contentsOf: url)

        let decoded = try JSONDecoder().decode(
            [String: String].self,
            from: data
        )

        guard decoded.count == 683,
              (1...683).allSatisfy({
                  decoded[String($0)] != nil
              }) else {
            throw VocabularyError.invalidVocabulary
        }

        vocabulary = decoded
    }

    func words(for ids: [Int]) throws -> [String] {

        try ids.map { id in

            guard let word = vocabulary[String(id)] else {
                throw VocabularyError.unknownID(id)
            }

            return word
        }
    }
}

nonisolated enum VocabularyError: LocalizedError {

    case fileNotFound
    case invalidVocabulary
    case unknownID(Int)

    var errorDescription: String? {

        switch self {

        case .fileNotFound:
            return "Vocabulary file not found."

        case .invalidVocabulary:
            return "Invalid vocabulary."

        case .unknownID(let id):
            return "Unknown gloss ID: \(id)"
        }
    }
}
