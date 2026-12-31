import Foundation
import WidgetKit

struct SavedPhraseWidgetItem: Codable {
    let id: UUID
    let text: String
    let categoryIcon: String
}

enum SavedPhrasesWidgetSnapshot {
    static let appGroupIdentifier = "group.com.shahadalsomali.Wassel.savedphrases"
    static let phrasesKey = "savedPhrasesForWidget"
    static let widgetKind = "WasselSavedPhrases"

    static func publish(_ phrases: [Phrase]) {
        let items = phrases.map {
            SavedPhraseWidgetItem(id: $0.id, text: $0.text, categoryIcon: $0.category.icon)
        }
        guard let defaults = UserDefaults(suiteName: appGroupIdentifier),
              let data = try? JSONEncoder().encode(items) else {
            return
        }
        defaults.set(data, forKey: phrasesKey)
        WidgetCenter.shared.reloadTimelines(ofKind: widgetKind)
    }
}
