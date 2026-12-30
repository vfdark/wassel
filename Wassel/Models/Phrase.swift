import Foundation
import Observation

struct Phrase: Identifiable, Codable {
    var id = UUID()
    var text: String
    var category: PhraseCategory
}
