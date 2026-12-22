import Foundation
import Observation

@Observable
final class SavedPhrasesViewModel {
    let store: PhraseStore
    var searchText = ""
    var selected: PhraseCategory?          // nil = الكل
    var isEditing = false
    let stripCategories: [PhraseCategory] = [.cafe, .restaurant, .health, .travel, .transport, .sport]

    init(store: PhraseStore) { self.store = store }

    var isEmpty: Bool { store.phrases.isEmpty }

    var filtered: [Phrase] {
        store.phrases.filter {
            (selected == nil || $0.category == selected) &&
            (searchText.isEmpty || $0.text.localizedStandardContains(searchText))
        }
    }

    func delete(_ phrase: Phrase) { store.delete(phrase) }
}

