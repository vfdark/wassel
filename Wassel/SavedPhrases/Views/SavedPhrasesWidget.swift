import Foundation
import WidgetKit

enum SavedPhrasesWidgetSnapshot {
    static let appGroupIdentifier = "group.com.shahadalsomali.Wassel"
    static let phrasesKey = "savedPhrasesForWidget"
    static let widgetKind = "WasselSavedPhrases"

    static func publish(_ phrases: [Phrase]) {
        guard let defaults = UserDefaults(suiteName: appGroupIdentifier),
              let data = try? JSONEncoder().encode(phrases.map(\.text)) else {
            return
        }
        defaults.set(data, forKey: phrasesKey)
        WidgetCenter.shared.reloadTimelines(ofKind: widgetKind)
    }
}
