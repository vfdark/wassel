import Foundation
import Observation

@Observable
final class SavedPhrasesViewModel {
    let store: PhraseStore
    var searchText = ""
    var selected: PhraseCategory?          // nil = الكل
    var isEditing = false
    var stripCategories: [PhraseCategory] {
        let savedCategories = Set(store.phrases.map(\.category))
        return PhraseCategory.allCases.filter { savedCategories.contains($0) }
    }

    init(store: PhraseStore) { self.store = store }

    var isEmpty: Bool { store.phrases.isEmpty }

    var filtered: [Phrase] {
        store.phrases.filter {
            (selected == nil || $0.category == selected) &&
            (searchText.isEmpty || $0.text.localizedStandardContains(searchText))
        }
    }

    func delete(_ phrase: Phrase) throws {
        try store.delete(phrase)
        if let selected, !stripCategories.contains(selected) {
            self.selected = nil
        }
    }
}

