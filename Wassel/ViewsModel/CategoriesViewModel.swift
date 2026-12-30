import Foundation
import Observation

@Observable
final class CategoriesViewModel {
    var searchText = ""

    var results: [PhraseCategory] {
        searchText.isEmpty ? PhraseCategory.allCases
            : PhraseCategory.allCases.filter { $0.title.localizedStandardContains(searchText) }
    }
}
