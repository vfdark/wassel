//
//  TranslationManager.swift
//  WaslMLTest
//
//  Created by wateen Alrumayh on 23/12/2026.
//


import Foundation

// MARK: - Translation Method

enum TranslationMethod: String, Codable {

    case exact
    case rule
    case ambiguous
    case unknown
}

// MARK: - Translation Result

struct TranslationResult: Codable {

    let text: String
    let method: TranslationMethod
    let alternatives: [String]?
    let rule: String?

    init(
        text: String,
        method: TranslationMethod,
        alternatives: [String]? = nil,
        rule: String? = nil
    ) {

        self.text = text
        self.method = method
        self.alternatives = alternatives
        self.rule = rule
    }
}

// MARK: - Translation Rule

private struct TranslationRule: Decodable {

    let prefix: String
    let output: String
    let vocabulary: [String: String]
}

// MARK: - Translation Manager

final class TranslationManager {

    private let dictionary: [String: String]

    private let ambiguous: [String: [String]]

    private let rules: [TranslationRule]

    init() throws {

        dictionary = try Self.loadJSON(
            "gloss_dictionary",
            as: [String: String].self
        )

        ambiguous = try Self.loadJSON(
            "ambiguous_glosses",
            as: [String: [String]].self
        )

        let loadedRules = try Self.loadJSON(
            "translation_rules",
            as: [TranslationRule].self
        )

        // More specific rules first

        rules = loadedRules.sorted {

            $0.prefix.split(
                whereSeparator: { $0.isWhitespace }
            ).count >

            $1.prefix.split(
                whereSeparator: { $0.isWhitespace }
            ).count
        }
    }

    // MARK: - Load JSON

    private static func loadJSON<T: Decodable>(
        _ filename: String,
        as type: T.Type
    ) throws -> T {

        guard let url = Bundle.main.url(
            forResource: filename,
            withExtension: "json"
        ) else {
            throw TranslationError.fileNotFound(filename)
        }

        let data = try Data(contentsOf: url)

        return try JSONDecoder().decode(
            type,
            from: data
        )
    }

    // MARK: - Translate Words

    func translate(words: [String]) -> TranslationResult {

        translate(
            gloss: words.joined(separator: " ")
        )
    }

    // MARK: - Translate Gloss

    func translate(gloss: String) -> TranslationResult {

        let original = gloss

        let normalized = gloss
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")

        // 1. Ambiguous sequence

        if let alternatives = ambiguous[normalized] {

            return TranslationResult(
                text: original,
                method: .ambiguous,
                alternatives: alternatives
            )
        }

        // 2. Exact match

        if let text = dictionary[normalized] {

            return TranslationResult(
                text: text,
                method: .exact
            )
        }

        // 3. Rule-based translation

        for rule in rules {

            let prefix = rule.prefix + " "

            guard normalized.hasPrefix(prefix) else {
                continue
            }

            let remaining = String(
                normalized.dropFirst(prefix.count)
            )

            if let word = rule.vocabulary[remaining] {

                let text = rule.output + " " + word

                return TranslationResult(
                    text: text,
                    method: .rule,
                    rule: rule.prefix
                )
            }
        }

        // 4. Unknown sequence

        return TranslationResult(
            text: original,
            method: .unknown
        )
    }
}

// MARK: - Errors

enum TranslationError: LocalizedError {

    case fileNotFound(String)

    var errorDescription: String? {

        switch self {

        case .fileNotFound(let filename):

            return "\(filename).json not found."
        }
    }
}
