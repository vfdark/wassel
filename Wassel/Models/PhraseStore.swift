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

    func add(_ text: String, to category: PhraseCategory) {
        if let i = phrases.firstIndex(where: { $0.text == text }) {
            phrases[i].category = category
        } else {
            phrases.insert(Phrase(text: text, category: category), at: 0)
        }
    }

    func delete(_ phrase: Phrase) { phrases.removeAll { $0.id == phrase.id } }
}
