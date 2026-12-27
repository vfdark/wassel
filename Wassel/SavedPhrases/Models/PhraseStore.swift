import Foundation
import Observation

// Single source of truth shared by the ViewModels
@Observable
final class PhraseStore {
    private let key: String

    private(set) var phrases: [Phrase] = [] {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(phrases), forKey: key) }
    }

    init(key: String = "savedPhrases") {
        self.key = key
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode([Phrase].self, from: data) {
            phrases = saved
        }
    }

    func contains(_ text: String) -> Bool {
        let key = normalized(text)
        return phrases.contains { normalized($0.text) == key }
    }

    @discardableResult
    func remove(_ text: String) -> Bool {
        guard contains(text) else { return false }
        let key = normalized(text)
        phrases.removeAll { normalized($0.text) == key }
        return true
    }

    func add(_ text: String, to category: PhraseCategory) {
        let text = normalized(text)
        guard !text.isEmpty else { return }
        if let i = phrases.firstIndex(where: { normalized($0.text) == text }) {
            phrases[i].category = category
        } else {
            phrases.insert(Phrase(text: text, category: category), at: 0)
        }
    }

    private func normalized(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func delete(_ phrase: Phrase) { phrases.removeAll { $0.id == phrase.id } }
}
