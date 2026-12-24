import Foundation
import Observation

@Observable
final class SavePhraseViewModel {
    let text: String
    var selected: PhraseCategory?
    private let store: PhraseStore

    init(text: String, store: PhraseStore) {
        self.text = text
        self.store = store
    }

    var quickCategories: [PhraseCategory] {
        var list: [PhraseCategory] = [.cafe, .restaurant, .health, .transport, .work]
        if let selected, !list.contains(selected) { list[4] = selected }
        return list
    }

    var canSave: Bool { selected != nil }

    func save() {
        guard let selected else { return }
        store.add(text, to: selected)
    }
}
