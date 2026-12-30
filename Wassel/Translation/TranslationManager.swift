//
//  TranslationManager.swift
//  WaslMLTest
//
//  Created by wateen Alrumayh on 23/12/2026.
//


import Foundation

// MARK: - Translation Method

nonisolated enum TranslationMethod: String, Codable {

    case exact
    case rule
    case ambiguous
    case unknown
}

// MARK: - Translation Result

nonisolated struct TranslationResult: Codable {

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

nonisolated private struct TranslationRule: Decodable {

    let prefix: String
    let output: String
    let vocabulary: [String: String]
    let standalone: String?
    let coordinate: Bool?
}

nonisolated private struct LexicalEntry: Decodable {
    let display: String
    let category: String
    let contextual: Bool
}

nonisolated private struct NounPredicate: Decodable {
    let text: String
    let gender: String
}

nonisolated private struct PredicateAdjective: Decodable {
    let m: String
    let f: String
}

nonisolated private struct TranslationConfig: Decodable {
    let version: Int
    let rules: [TranslationRule]
    let lexicon: [String: LexicalEntry]
    let standaloneWords: [String: String]
    let nounPredicates: [String: NounPredicate]
    let adjectives: [String: PredicateAdjective]
}

// MARK: - Translation Manager

nonisolated final class TranslationManager {

    private let dictionary: [String: String]

    private let ambiguous: [String: [String]]

    private let rules: [TranslationRule]
    private let lexicon: [String: LexicalEntry]
    private let standaloneWords: [String: String]
    private let nounPredicates: [String: NounPredicate]
    private let adjectives: [String: PredicateAdjective]

    init() throws {

        let rawDictionary = try Self.loadJSON(
            "gloss_dictionary",
            as: [String: String].self
        )

        // Retain existing exact translations, but make whitespace variants reachable.
        // Prefer the original canonical key if both variants exist.
        var normalizedDictionary = rawDictionary
        for key in rawDictionary.keys.sorted() {
            let canonical = Self.normalize(key)
            if normalizedDictionary[canonical] == nil {
                normalizedDictionary[canonical] = rawDictionary[key]
            }
        }
        dictionary = normalizedDictionary

        ambiguous = try Self.loadJSON(
            "ambiguous_glosses",
            as: [String: [String]].self
        )

        let config = try Self.loadJSON(
            "translation_rules",
            as: TranslationConfig.self
        )
        lexicon = config.lexicon
        standaloneWords = config.standaloneWords
        nounPredicates = config.nounPredicates
        adjectives = config.adjectives
        let loadedRules = config.rules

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

    nonisolated(unsafe) static let shared = try? TranslationManager()

    func display(_ words: [String]) -> String {
        let result = translate(words: words)
        if result.method != .ambiguous { return result.text }
        return words.map { lexicon[$0]?.display ?? $0 }.joined(separator: " ")
    }

    // MARK: - Translate Words

    func translate(words: [String]) -> TranslationResult {

        translate(
            gloss: words.joined(separator: " ")
        )
    }

    // MARK: - Translate Gloss

    func translate(gloss: String) -> TranslationResult {
        translate(gloss: gloss, depth: 0)
    }

    private static func normalize(_ text: String) -> String {
        text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }

    private func translate(gloss: String, depth: Int) -> TranslationResult {

        let original = gloss
        let normalized = Self.normalize(gloss)
        guard depth < 5, !normalized.isEmpty else {
            return TranslationResult(text: original, method: .unknown)
        }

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

            if normalized == rule.prefix,
               let standalone = rule.standalone {
                return TranslationResult(
                    text: standalone,
                    method: .rule,
                    rule: rule.prefix
                )
            }


            let prefix = rule.prefix + " "

            guard normalized.hasPrefix(prefix) else {
                continue
            }

            let remaining = String(
                normalized.dropFirst(prefix.count)
            )

            if let word = rule.vocabulary[remaining] {
                let text = Self.normalize(rule.output + " " + word)
                return TranslationResult(
                    text: text, method: .rule, rule: rule.prefix
                )
            }

            // Only coordinate explicit "و" and only if every object is
            // allowed by the SAME grammatical rule. Never guess missing words.
            if rule.coordinate == true {
                let parts = remaining.components(separatedBy: " و ")
                if parts.count >= 2 && parts.count <= 4 {
                    let values = parts.compactMap { rule.vocabulary[$0] }
                    if values.count == parts.count {
                        let text = Self.normalize(
                            rule.output + " " + values.joined(separator: " و")
                        )
                        return TranslationResult(
                            text: text, method: .rule, rule: rule.prefix
                        )
                    }
                }
            }
        }



        let destinations = [
            ("انا", "أنا أريد الذهاب إلى"),
            ("هو", "هو يريد الذهاب إلى"),
            ("انت", "أنت تريد الذهاب إلى")
        ]

        for (subject, phrase) in destinations {
            let prefix = subject + " رغبه "

            guard normalized.hasPrefix(prefix) else {
                continue
            }

            let remaining = String(
                normalized.dropFirst(prefix.count)
            )

            if let destinationRule = rules.first(where: {
                $0.prefix == subject + " رغبه ذهاب"
            }),
            let place = destinationRule.vocabulary[remaining] {

                let proposal = phrase + " " + place

                return TranslationResult(
                    text: "ترجمة مقترحة: " + proposal,
                    method: .ambiguous,
                    alternatives: [proposal],
                    rule: "inferred_destination"
                )
            }
        }

        // Compact noun + adjective predications, with reviewed gender agreement.
        let tokens = normalized.split(separator: " ").map(String.init)
        if tokens.count == 2,
           let noun = nounPredicates[tokens[0]],
           let adjective = adjectives[tokens[1]] {
            let descriptive = noun.gender == "f" ? adjective.f : adjective.m
            return TranslationResult(
                text: noun.text + " " + descriptive,
                method: .rule, rule: "noun_adjective"
            )
        }

        // An unambiguous word is still useful; do not imply a complete sentence.
        if let word = standaloneWords[normalized] {
            return TranslationResult(text: word, method: .rule, rule: "lexical")
        }

        let greetingPrefix = "السلام_عليكم "

        if normalized.hasPrefix(greetingPrefix) {
            let rest = String(
                normalized.dropFirst(greetingPrefix.count)
            )

            let result = translate(gloss: rest, depth: depth + 1)

            switch result.method {
            case .exact, .rule:
                return TranslationResult(
                    text: "السلام عليكم، " + result.text,
                    method: .rule
                )

            case .ambiguous:
                return TranslationResult(
                    text: original,
                    method: .ambiguous,
                    alternatives: result.alternatives?.map {
                        "السلام عليكم، " + $0
                    }
                )

            case .unknown:
                break
            }
        }

        // Explicit time adjuncts, applied only to an otherwise recognized
        // subject-led generated clause. Do not infer past tense.
        let times = ["الان": "الآن", "اليوم": "اليوم", "غدا": "غدًا"]
        let subjectPrefixes = ["انا ", "هو ", "انت "]
        for (rawTime, arabicTime) in times {
            let suffix = " " + rawTime
            let prefix = rawTime + " "
            let rest: String
            if normalized.hasSuffix(suffix) {
                rest = String(normalized.dropLast(suffix.count))
            } else if normalized.hasPrefix(prefix) {
                rest = String(normalized.dropFirst(prefix.count))
            } else {
                continue
            }
            guard subjectPrefixes.contains(where: { rest.hasPrefix($0) }) else {
                continue
            }
            let result = translate(gloss: rest, depth: depth + 1)
            if result.method == .rule && !result.text.hasSuffix("؟") &&
                !result.text.hasSuffix("…") {
                return TranslationResult(
                    text: result.text + " " + arabicTime,
                    method: .rule, rule: "explicit_time"
                )
            }
        }

        // A yes/no question can be assembled only for a recognized
        // subject-led rule, when the question marker is explicit.
        let questionPrefix = "استفهام "
        if normalized.hasPrefix(questionPrefix) {
            let rest = String(normalized.dropFirst(questionPrefix.count))
            if subjectPrefixes.contains(where: { rest.hasPrefix($0) }) {
                let result = translate(gloss: rest, depth: depth + 1)
                if result.method == .rule && !result.text.hasSuffix("؟") &&
                    !result.text.hasSuffix("…") && !result.text.hasPrefix("هل ") {
                    return TranslationResult(
                        text: "هل " + result.text + "؟",
                        method: .rule, rule: "explicit_question"
                    )
                }
            }
        }

        // Display-only cleanup, NOT a translation. Context-dependent glosses
        // retain their original labels because the intended meaning is unknown.
        let readableGloss = tokens.map { token in
            guard let entry = lexicon[token] else {
                return token
            }
            return entry.display
        }.joined(separator: " ")
        return TranslationResult(
            text: readableGloss,
            method: .unknown
        )
    }
}

// MARK: - Errors

nonisolated enum TranslationError: LocalizedError {

    case fileNotFound(String)

    var errorDescription: String? {

        switch self {

        case .fileNotFound(let filename):

            return "\(filename).json not found."
        }
    }
}
